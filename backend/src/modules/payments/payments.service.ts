import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';
import { CreatePaymentDto } from '../orders/dto/order.dto';
import { OrderStatus, PaymentStatus } from '@prisma/client';
import { EventsGateway } from '../../gateway/events.gateway';

@Injectable()
export class PaymentsService {
  constructor(
    private prisma: PrismaService,
    private eventsGateway: EventsGateway,
  ) {}

  async create(dto: CreatePaymentDto) {
    const order = await this.prisma.order.findUnique({
      where: { id: dto.orderId },
    });

    if (!order) {
      throw new NotFoundException('Order not found');
    }

    const payment = await this.prisma.$transaction(async (tx) => {
      const created = await tx.payment.create({
        data: {
          orderId: dto.orderId,
          amount: order.total,
          method: dto.method,
          status: PaymentStatus.COMPLETED,
          reference: dto.reference,
          paidAt: new Date(),
        },
      });

      const updatedOrder = await tx.order.update({
        where: { id: dto.orderId },
        data: { status: OrderStatus.PAID },
        include: {
          items: true,
          table: true,
          payments: true,
        },
      });

      return { payment: created, order: updatedOrder };
    });

    this.eventsGateway.emitOrderUpdate(
      payment.order.restaurantId,
      payment.order,
    );

    return payment;
  }

  findByOrder(orderId: string) {
    return this.prisma.payment.findMany({
      where: { orderId },
      orderBy: { createdAt: 'desc' },
    });
  }
}
