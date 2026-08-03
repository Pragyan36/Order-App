import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';
import { OrderStatus } from '@prisma/client';

@Injectable()
export class DashboardService {
  constructor(private prisma: PrismaService) {}

  async getStats(restaurantId: string) {
    const today = new Date();
    today.setHours(0, 0, 0, 0);

    const [
      todayOrders,
      todayRevenue,
      activeTables,
      pendingOrders,
      recentOrders,
    ] = await Promise.all([
      this.prisma.order.count({
        where: { restaurantId, createdAt: { gte: today } },
      }),
      this.prisma.order.aggregate({
        where: {
          restaurantId,
          createdAt: { gte: today },
          status: { in: [OrderStatus.PAID, OrderStatus.COMPLETED] },
        },
        _sum: { total: true },
      }),
      this.prisma.table.count({
        where: { restaurantId, status: 'OCCUPIED', isActive: true },
      }),
      this.prisma.order.count({
        where: {
          restaurantId,
          status: { in: [OrderStatus.PLACED, OrderStatus.ACCEPTED] },
        },
      }),
      this.prisma.order.findMany({
        where: { restaurantId },
        include: {
          table: true,
          items: true,
        },
        orderBy: { createdAt: 'desc' },
        take: 10,
      }),
    ]);

    return {
      todayOrders,
      todayRevenue: todayRevenue._sum.total ?? 0,
      activeTables,
      pendingOrders,
      recentOrders,
    };
  }

  async getReports(restaurantId: string) {
    const today = this.startOfDay(new Date());
    const weekStart = new Date(today);
    weekStart.setDate(weekStart.getDate() - 6);
    const monthStart = new Date(today);
    monthStart.setDate(monthStart.getDate() - 29);

    const revenueStatuses: OrderStatus[] = [
      OrderStatus.PAID,
      OrderStatus.COMPLETED,
      OrderStatus.SERVED,
    ];
    const activeStatuses = Object.values(OrderStatus).filter(
      (status) => status !== OrderStatus.CANCELLED,
    );
    const periodWhere = (start: Date) => ({
      restaurantId,
      createdAt: { gte: start },
    });

    const [
      todayOrders,
      weekOrders,
      monthOrders,
      todayRevenueOrders,
      weekRevenueOrders,
      monthRevenueOrders,
      todayRevenue,
      weekRevenue,
      monthRevenue,
      statusGroups,
      recentOrdersForDaily,
      orderItems,
    ] = await Promise.all([
      this.prisma.order.count({
        where: { ...periodWhere(today), status: { in: activeStatuses } },
      }),
      this.prisma.order.count({
        where: { ...periodWhere(weekStart), status: { in: activeStatuses } },
      }),
      this.prisma.order.count({
        where: { ...periodWhere(monthStart), status: { in: activeStatuses } },
      }),
      this.prisma.order.count({
        where: { ...periodWhere(today), status: { in: revenueStatuses } },
      }),
      this.prisma.order.count({
        where: { ...periodWhere(weekStart), status: { in: revenueStatuses } },
      }),
      this.prisma.order.count({
        where: { ...periodWhere(monthStart), status: { in: revenueStatuses } },
      }),
      this.prisma.order.aggregate({
        where: { ...periodWhere(today), status: { in: revenueStatuses } },
        _sum: { total: true },
      }),
      this.prisma.order.aggregate({
        where: { ...periodWhere(weekStart), status: { in: revenueStatuses } },
        _sum: { total: true },
      }),
      this.prisma.order.aggregate({
        where: { ...periodWhere(monthStart), status: { in: revenueStatuses } },
        _sum: { total: true },
      }),
      this.prisma.order.groupBy({
        by: ['status'],
        where: { restaurantId },
        _count: { _all: true },
      }),
      this.prisma.order.findMany({
        where: {
          restaurantId,
          createdAt: { gte: weekStart },
          status: { in: activeStatuses },
        },
        select: { createdAt: true, total: true, status: true },
      }),
      this.prisma.orderItem.findMany({
        where: {
          order: {
            restaurantId,
            createdAt: { gte: monthStart },
            status: { in: activeStatuses },
          },
        },
        select: { name: true, quantity: true, totalPrice: true },
      }),
    ]);

    const ordersByStatus = statusGroups.reduce<Record<string, number>>(
      (acc, row) => {
        acc[row.status] = row._count._all;
        return acc;
      },
      {},
    );

    const dailyMap = new Map<string, { orders: number; revenue: number }>();
    for (let i = 0; i < 7; i++) {
      const day = new Date(weekStart);
      day.setDate(day.getDate() + i);
      dailyMap.set(this.formatDateKey(day), { orders: 0, revenue: 0 });
    }

    for (const order of recentOrdersForDaily) {
      const key = this.formatDateKey(order.createdAt);
      if (!dailyMap.has(key)) continue;
      const entry = dailyMap.get(key)!;
      entry.orders += 1;
      if (revenueStatuses.includes(order.status)) {
        entry.revenue += Number(order.total);
      }
    }

    const itemMap = new Map<string, { quantity: number; revenue: number }>();
    for (const item of orderItems) {
      const current = itemMap.get(item.name) ?? { quantity: 0, revenue: 0 };
      current.quantity += item.quantity;
      current.revenue += Number(item.totalPrice);
      itemMap.set(item.name, current);
    }

    const topItems = [...itemMap.entries()]
      .map(([name, stats]) => ({
        name,
        quantity: stats.quantity,
        revenue: stats.revenue,
      }))
      .sort((a, b) => b.quantity - a.quantity)
      .slice(0, 8);

    return {
      summary: {
        today: this.buildPeriodSummary(
          todayOrders,
          todayRevenueOrders,
          todayRevenue._sum.total,
        ),
        week: this.buildPeriodSummary(
          weekOrders,
          weekRevenueOrders,
          weekRevenue._sum.total,
        ),
        month: this.buildPeriodSummary(
          monthOrders,
          monthRevenueOrders,
          monthRevenue._sum.total,
        ),
      },
      ordersByStatus,
      dailySales: [...dailyMap.entries()].map(([date, stats]) => ({
        date,
        orders: stats.orders,
        revenue: stats.revenue,
      })),
      topItems,
    };
  }

  private startOfDay(date: Date) {
    const copy = new Date(date);
    copy.setHours(0, 0, 0, 0);
    return copy;
  }

  private formatDateKey(date: Date) {
    const year = date.getFullYear();
    const month = `${date.getMonth() + 1}`.padStart(2, '0');
    const day = `${date.getDate()}`.padStart(2, '0');
    return `${year}-${month}-${day}`;
  }

  private buildPeriodSummary(
    orders: number,
    revenueOrders: number,
    revenueTotal: unknown,
  ) {
    const revenue = Number(revenueTotal ?? 0);
    return {
      orders,
      revenue,
      averageOrderValue:
        revenueOrders > 0 ? revenue / revenueOrders : 0,
    };
  }
}
