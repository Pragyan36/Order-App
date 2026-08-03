import {
  Injectable,
  NotFoundException,
  BadRequestException,
} from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';
import { CreateOrderDto, UpdateOrderStatusDto, AddOrderItemsDto, OrderItemDto } from './dto/order.dto';
import { OrderStatus, TableStatus } from '@prisma/client';
import { EventsGateway } from '../../gateway/events.gateway';
import { TablesService } from '../tables/tables.service';
import { Decimal } from '@prisma/client/runtime/library';

@Injectable()
export class OrdersService {
  constructor(
    private prisma: PrismaService,
    private eventsGateway: EventsGateway,
    private tablesService: TablesService,
  ) {}

  private orderInclude = {
    items: { include: { menuItem: true, variant: true } },
    table: true,
    tableParty: true,
    customer: {
      select: { id: true, firstName: true, lastName: true, email: true },
    },
    payments: true,
    staffAssignments: {
      include: {
        staff: {
          select: { id: true, firstName: true, lastName: true },
        },
      },
    },
  };

  async findAll(
    restaurantId: string,
    status?: OrderStatus,
    tableId?: string,
  ) {
    return this.prisma.order.findMany({
      where: {
        restaurantId,
        ...(status && { status }),
        ...(tableId && { tableId }),
      },
      include: this.orderInclude,
      orderBy: { createdAt: 'desc' },
    });
  }

  async findLive(restaurantId: string) {
    return this.prisma.order.findMany({
      where: {
        restaurantId,
        status: {
          in: [
            OrderStatus.PLACED,
            OrderStatus.ACCEPTED,
            OrderStatus.PREPARING,
            OrderStatus.READY,
            OrderStatus.SERVED,
          ],
        },
      },
      include: this.orderInclude,
      orderBy: { createdAt: 'asc' },
    });
  }

  async findKitchen(restaurantId: string) {
    return this.prisma.order.findMany({
      where: {
        restaurantId,
        status: {
          in: [
            OrderStatus.PLACED,
            OrderStatus.ACCEPTED,
            OrderStatus.PREPARING,
            OrderStatus.READY,
            OrderStatus.SERVED,
            OrderStatus.COMPLETED,
            OrderStatus.PAID,
          ],
        },
      },
      include: this.orderInclude,
      orderBy: { createdAt: 'asc' },
    });
  }

  async findByCustomer(customerId: string) {
    return this.prisma.order.findMany({
      where: { customerId },
      include: this.orderInclude,
      orderBy: { createdAt: 'desc' },
    });
  }

  async findOne(id: string) {
    const order = await this.prisma.order.findUnique({
      where: { id },
      include: this.orderInclude,
    });

    if (!order) {
      throw new NotFoundException('Order not found');
    }

    return order;
  }

  async create(dto: CreateOrderDto, customerId?: string) {
    const restaurant = await this.prisma.restaurant.findUnique({
      where: { id: dto.restaurantId },
    });

    if (!restaurant) {
      throw new NotFoundException('Restaurant not found');
    }

    const table = await this.prisma.table.findUnique({
      where: { id: dto.tableId },
      include: {
        parties: {
          where: { status: 'ACTIVE' },
        },
      },
    });

    if (!table) {
      throw new NotFoundException('Table not found');
    }

    const activeParties = table.parties ?? [];
    if (activeParties.length > 0 && !dto.tablePartyId) {
      throw new BadRequestException(
        'This table is split into parties. Select a party to place the order.',
      );
    }

    if (dto.tablePartyId) {
      const party = activeParties.find((p) => p.id === dto.tablePartyId);
      if (!party) {
        throw new BadRequestException('Invalid or inactive table party');
      }
    }

    const orderItemsData = await this.buildOrderItemsData(dto.items);

    const subtotal = orderItemsData.reduce(
      (sum, item) => sum.add(item.totalPrice),
      new Decimal(0),
    );

    const { taxAmount, serviceCharge, total } = this.calculateTotals(
      subtotal,
      restaurant.taxRate,
      restaurant.serviceChargeRate,
      restaurant.taxEnabled,
      restaurant.serviceChargeEnabled,
    );

    const lastOrder = await this.prisma.order.findFirst({
      where: { restaurantId: dto.restaurantId },
      orderBy: { orderNumber: 'desc' },
    });

    const orderNumber = (lastOrder?.orderNumber ?? 1000) + 1;

    const order = await this.prisma.$transaction(async (tx) => {
      const created = await tx.order.create({
        data: {
          orderNumber,
          restaurantId: dto.restaurantId,
          branchId: dto.branchId,
          tableId: dto.tableId,
          tablePartyId: dto.tablePartyId,
          customerId,
          notes: dto.notes,
          subtotal,
          taxAmount,
          serviceCharge,
          total,
          items: { create: orderItemsData },
        },
        include: this.orderInclude,
      });

      await tx.table.update({
        where: { id: dto.tableId },
        data: { status: TableStatus.OCCUPIED },
      });

      return created;
    });

    this.eventsGateway.emitOrderUpdate(dto.restaurantId, order);

    return order;
  }

  private async buildOrderItemsData(items: OrderItemDto[]) {
    const menuItemIds = items.map((i) => i.menuItemId);
    const menuItems = await this.prisma.menuItem.findMany({
      where: { id: { in: menuItemIds }, isAvailable: true },
      include: { variants: true },
    });

    if (menuItems.length !== menuItemIds.length) {
      throw new BadRequestException('Some menu items are unavailable');
    }

    return items.map((item) => {
      const menuItem = menuItems.find((m) => m.id === item.menuItemId)!;
      const variant = item.variantId
        ? menuItem.variants.find((v) => v.id === item.variantId)
        : null;

      const unitPrice = variant
        ? new Decimal(variant.price)
        : new Decimal(menuItem.price);

      return {
        menuItemId: item.menuItemId,
        variantId: item.variantId,
        name: menuItem.name,
        variantName: variant?.name,
        quantity: item.quantity,
        unitPrice,
        totalPrice: unitPrice.mul(item.quantity),
        notes: item.notes,
      };
    });
  }

  private calculateTotals(
    subtotal: Decimal,
    taxRate: Decimal | number,
    serviceChargeRate: Decimal | number,
    taxEnabled = true,
    serviceChargeEnabled = true,
  ) {
    const taxAmount = taxEnabled
      ? subtotal.mul(taxRate).div(100)
      : new Decimal(0);
    const serviceCharge = serviceChargeEnabled
      ? subtotal.mul(serviceChargeRate).div(100)
      : new Decimal(0);
    const total = subtotal.add(taxAmount).add(serviceCharge);
    return { taxAmount, serviceCharge, total };
  }

  async addItems(id: string, dto: AddOrderItemsDto, customerId?: string) {
    const order = await this.findOne(id);

    if (
      order.status === OrderStatus.COMPLETED ||
      order.status === OrderStatus.CANCELLED ||
      order.status === OrderStatus.PAID
    ) {
      throw new BadRequestException('This order is already closed');
    }

    if (customerId && order.customerId && order.customerId !== customerId) {
      throw new BadRequestException('Not your order');
    }

    const restaurant = await this.prisma.restaurant.findUnique({
      where: { id: order.restaurantId },
    });

    if (!restaurant) {
      throw new NotFoundException('Restaurant not found');
    }

    const newItemsData = await this.buildOrderItemsData(dto.items);

    const updated = await this.prisma.$transaction(async (tx) => {
      await tx.orderItem.createMany({
        data: newItemsData.map((item) => ({
          ...item,
          orderId: id,
        })),
      });

      const allItems = await tx.orderItem.findMany({ where: { orderId: id } });
      const subtotal = allItems.reduce(
        (sum, item) => sum.add(item.totalPrice),
        new Decimal(0),
      );
      const { taxAmount, serviceCharge, total } = this.calculateTotals(
        subtotal,
        restaurant.taxRate,
        restaurant.serviceChargeRate,
        restaurant.taxEnabled,
        restaurant.serviceChargeEnabled,
      );

      return tx.order.update({
        where: { id },
        data: {
          subtotal,
          taxAmount,
          serviceCharge,
          total,
          ...(dto.notes
            ? {
                notes: order.notes
                  ? `${order.notes}\n${dto.notes}`
                  : dto.notes,
              }
            : {}),
        },
        include: this.orderInclude,
      });
    });

    this.eventsGateway.emitOrderUpdate(order.restaurantId, updated);

    return updated;
  }

  async updateStatus(id: string, dto: UpdateOrderStatusDto, staffId?: string) {
    const order = await this.findOne(id);
    const now = new Date();

    const statusTimestamps: Record<string, Date> = {};
    switch (dto.status) {
      case OrderStatus.ACCEPTED:
        statusTimestamps.acceptedAt = now;
        break;
      case OrderStatus.PREPARING:
        statusTimestamps.preparingAt = now;
        break;
      case OrderStatus.READY:
        statusTimestamps.readyAt = now;
        break;
      case OrderStatus.SERVED:
        statusTimestamps.servedAt = now;
        break;
      case OrderStatus.COMPLETED:
        statusTimestamps.completedAt = now;
        break;
    }

    const updated = await this.prisma.$transaction(async (tx) => {
      const result = await tx.order.update({
        where: { id },
        data: { status: dto.status, ...statusTimestamps },
        include: this.orderInclude,
      });

      if (staffId && dto.status === OrderStatus.ACCEPTED) {
        await tx.staffAssignment.upsert({
          where: { orderId_staffId: { orderId: id, staffId } },
          create: { orderId: id, staffId },
          update: {},
        });
      }

      if (
        dto.status === OrderStatus.COMPLETED ||
        dto.status === OrderStatus.PAID
      ) {
        await this.tablesService.syncTableStatus(order.tableId);
      }

      return result;
    });

    this.eventsGateway.emitOrderUpdate(order.restaurantId, updated);

    return updated;
  }
}
