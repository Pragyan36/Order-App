import {
  Injectable,
  NotFoundException,
  ConflictException,
  BadRequestException,
} from '@nestjs/common';
import { OrderStatus, TablePartyStatus, TableStatus } from '@prisma/client';
import { randomBytes } from 'crypto';
import { PrismaService } from '../../prisma/prisma.service';
import { CreateTableDto, SplitTableDto, UpdateTableDto } from './dto/table.dto';

const OPEN_ORDER_STATUSES: OrderStatus[] = [
  OrderStatus.PLACED,
  OrderStatus.ACCEPTED,
  OrderStatus.PREPARING,
  OrderStatus.READY,
  OrderStatus.SERVED,
];

@Injectable()
export class TablesService {
  constructor(private prisma: PrismaService) {}

  private partyInclude = {
    orders: {
      where: { status: { in: OPEN_ORDER_STATUSES } },
      include: { items: true },
      orderBy: { createdAt: 'desc' as const },
      take: 1,
    },
  };

  private tableInclude = {
    parties: {
      where: { status: TablePartyStatus.ACTIVE },
      orderBy: { partyNumber: 'asc' as const },
      include: this.partyInclude,
    },
    orders: {
      where: {
        status: { in: OPEN_ORDER_STATUSES },
        tablePartyId: null,
      },
      orderBy: { createdAt: 'desc' as const },
      take: 1,
      include: { items: true },
    },
  };

  private mapTableResponse(
    table: any,
    selectedParty?: any,
    requiresPartySelection = false,
  ) {
    const parties = (table.parties ?? []).map((party: any) =>
      this.mapParty(party),
    );
    const activeParties = parties.filter((p: any) => p.status === 'ACTIVE');

    return {
      ...table,
      parties,
      activePartyCount: activeParties.length,
      requiresPartySelection,
      selectedParty: selectedParty ? this.mapParty(selectedParty) : null,
      currentOrder: table.orders?.[0] ?? null,
    };
  }

  private mapParty(party: any) {
    return {
      id: party.id,
      tableId: party.tableId,
      partyNumber: party.partyNumber,
      label: party.label,
      status: party.status,
      qrCode: party.qrCode,
      currentOrder: party.orders?.[0] ?? null,
    };
  }

  findAll(restaurantId: string, branchId?: string) {
    return this.prisma.table
      .findMany({
        where: {
          restaurantId,
          ...(branchId && { branchId }),
          isActive: true,
        },
        include: this.tableInclude,
        orderBy: { number: 'asc' },
      })
      .then((tables) => tables.map((table) => this.mapTableResponse(table)));
  }

  async findByQrCode(qrCode: string) {
    const party = await this.prisma.tableParty.findUnique({
      where: { qrCode },
      include: {
        table: {
          include: {
            restaurant: true,
            branch: true,
            parties: {
              where: { status: TablePartyStatus.ACTIVE },
              orderBy: { partyNumber: 'asc' },
              include: this.partyInclude,
            },
            orders: {
              where: {
                status: { in: OPEN_ORDER_STATUSES },
                tablePartyId: null,
              },
              include: { items: true },
              orderBy: { createdAt: 'desc' },
              take: 1,
            },
          },
        },
        ...this.partyInclude,
      },
    });

    if (party?.table?.isActive) {
      return this.mapTableResponse(party.table, party, false);
    }

    const table = await this.prisma.table.findUnique({
      where: { qrCode },
      include: {
        restaurant: true,
        branch: true,
        ...this.tableInclude,
      },
    });

    if (!table || !table.isActive) {
      throw new NotFoundException('Table not found');
    }

    const activeParties = table.parties ?? [];
    const requiresPartySelection = activeParties.length > 1;

    return this.mapTableResponse(table, undefined, requiresPartySelection);
  }

  async create(restaurantId: string, dto: CreateTableDto) {
    const qrCode = `TBL-${randomBytes(8).toString('hex').toUpperCase()}`;

    try {
      return await this.prisma.table.create({
        data: {
          restaurantId,
          branchId: dto.branchId,
          number: dto.number,
          qrCode,
          capacity: dto.capacity ?? 4,
        },
      });
    } catch {
      throw new ConflictException('Table number already exists');
    }
  }

  async splitTable(tableId: string, dto: SplitTableDto) {
    const table = await this.prisma.table.findUnique({
      where: { id: tableId },
      include: {
        parties: { orderBy: { partyNumber: 'asc' } },
      },
    });

    if (!table || !table.isActive) {
      throw new NotFoundException('Table not found');
    }

    if (dto.partyCount > table.capacity) {
      throw new BadRequestException(
        `This table can be split into at most ${table.capacity} parties`,
      );
    }

    const parties = [];

    for (let i = 1; i <= dto.partyCount; i++) {
      const existing = table.parties.find((p) => p.partyNumber === i);
      if (existing) {
        const updated = await this.prisma.tableParty.update({
          where: { id: existing.id },
          data: {
            status: TablePartyStatus.ACTIVE,
            closedAt: null,
            label: `Party ${i}`,
          },
          include: this.partyInclude,
        });
        parties.push(updated);
      } else {
        const created = await this.prisma.tableParty.create({
          data: {
            tableId,
            partyNumber: i,
            label: `Party ${i}`,
            qrCode: `${table.qrCode}-P${i}`,
          },
          include: this.partyInclude,
        });
        parties.push(created);
      }
    }

    if (table.parties.length > dto.partyCount) {
      const extras = table.parties.filter((p) => p.partyNumber > dto.partyCount);
      for (const extra of extras) {
        if (extra.status === TablePartyStatus.ACTIVE) {
          await this.closePartyInternal(extra.id);
        }
      }
    }

    await this.prisma.table.update({
      where: { id: tableId },
      data: { status: TableStatus.OCCUPIED },
    });

    const refreshed = await this.prisma.table.findUnique({
      where: { id: tableId },
      include: this.tableInclude,
    });

    return {
      table: this.mapTableResponse(refreshed),
      parties: parties.map((party) => this.mapParty(party)),
    };
  }

  async addParty(tableId: string) {
    const table = await this.prisma.table.findUnique({
      where: { id: tableId },
      include: {
        parties: { where: { status: TablePartyStatus.ACTIVE } },
      },
    });

    if (!table || !table.isActive) {
      throw new NotFoundException('Table not found');
    }

    const activeCount = table.parties.length;
    if (activeCount >= table.capacity) {
      throw new BadRequestException(
        `This table already has the maximum of ${table.capacity} parties`,
      );
    }

    const nextNumber =
      (await this.prisma.tableParty.aggregate({
        where: { tableId },
        _max: { partyNumber: true },
      }))._max.partyNumber ?? 0;

    const party = await this.prisma.tableParty.create({
      data: {
        tableId,
        partyNumber: nextNumber + 1,
        label: `Party ${nextNumber + 1}`,
        qrCode: `${table.qrCode}-P${nextNumber + 1}`,
      },
      include: this.partyInclude,
    });

    await this.prisma.table.update({
      where: { id: tableId },
      data: { status: TableStatus.OCCUPIED },
    });

    return this.mapParty(party);
  }

  async closeParty(partyId: string) {
    const party = await this.prisma.tableParty.findUnique({
      where: { id: partyId },
    });
    if (!party) {
      throw new NotFoundException('Party not found');
    }

    const openOrders = await this.prisma.order.count({
      where: {
        tablePartyId: partyId,
        status: { in: OPEN_ORDER_STATUSES },
      },
    });

    if (openOrders > 0) {
      throw new BadRequestException(
        'Close or complete the party order before closing this party',
      );
    }

    await this.closePartyInternal(partyId);
    await this.syncTableStatus(party.tableId);
    return { success: true };
  }

  private async closePartyInternal(partyId: string) {
    await this.prisma.tableParty.update({
      where: { id: partyId },
      data: {
        status: TablePartyStatus.CLOSED,
        closedAt: new Date(),
      },
    });
  }

  async syncTableStatus(tableId: string) {
    const activeParties = await this.prisma.tableParty.count({
      where: { tableId, status: TablePartyStatus.ACTIVE },
    });
    const openOrders = await this.prisma.order.count({
      where: {
        tableId,
        status: { in: OPEN_ORDER_STATUSES },
      },
    });

    const nextStatus =
      activeParties === 0 && openOrders === 0
        ? TableStatus.AVAILABLE
        : TableStatus.OCCUPIED;

    await this.prisma.table.update({
      where: { id: tableId },
      data: { status: nextStatus },
    });
  }

  async update(id: string, dto: UpdateTableDto) {
    const updated = await this.prisma.table.update({
      where: { id },
      data: dto,
      include: this.tableInclude,
    });

    if (dto.status === TableStatus.AVAILABLE) {
      await this.prisma.tableParty.updateMany({
        where: { tableId: id, status: TablePartyStatus.ACTIVE },
        data: {
          status: TablePartyStatus.CLOSED,
          closedAt: new Date(),
        },
      });
    }

    return this.mapTableResponse(updated);
  }

  async setStatus(id: string, status: TableStatus) {
    return this.update(id, { status });
  }

  async remove(id: string) {
    return this.prisma.table.update({
      where: { id },
      data: { isActive: false },
    });
  }

  async getPublicOverview(restaurantId: string) {
    const tables = await this.prisma.table.findMany({
      where: { restaurantId, isActive: true },
      select: {
        id: true,
        number: true,
        status: true,
        capacity: true,
        qrCode: true,
        parties: {
          where: { status: TablePartyStatus.ACTIVE },
          select: { id: true },
        },
      },
      orderBy: { number: 'asc' },
    });

    const counts = {
      available: 0,
      occupied: 0,
      reserved: 0,
      cleaning: 0,
    };

    for (const table of tables) {
      switch (table.status) {
        case 'AVAILABLE':
          counts.available += 1;
          break;
        case 'OCCUPIED':
          counts.occupied += 1;
          break;
        case 'RESERVED':
          counts.reserved += 1;
          break;
        case 'CLEANING':
          counts.cleaning += 1;
          break;
      }
    }

    return {
      total: tables.length,
      counts,
      tables: tables.map((table) => ({
        id: table.id,
        number: table.number,
        status: table.status,
        capacity: table.capacity,
        qrCode: table.qrCode,
        activePartyCount: table.parties.length,
        isSplit: table.parties.length > 1,
      })),
    };
  }
}
