import { Injectable } from '@nestjs/common';
import { Role } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { DeviceHeartbeatDto } from './dto/device.dto';

@Injectable()
export class DevicesService {
  constructor(private prisma: PrismaService) {}

  async heartbeat(
    dto: DeviceHeartbeatDto,
    user: {
      sub: string;
      role: Role;
      restaurantId?: string | null;
    },
  ) {
    const restaurantId = user.restaurantId ?? null;
    let companyId: string | null = null;

    if (restaurantId) {
      const restaurant = await this.prisma.restaurant.findUnique({
        where: { id: restaurantId },
        select: { companyId: true },
      });
      companyId = restaurant?.companyId ?? null;
    }

    const data = {
      deviceName: dto.deviceName,
      platform: dto.platform,
      appVersion: dto.appVersion,
      userId: user.sub,
      restaurantId,
      companyId,
      lastSeenAt: new Date(),
    };

    if (restaurantId) {
      return this.prisma.deviceSession.upsert({
        where: {
          deviceId_restaurantId: {
            deviceId: dto.deviceId,
            restaurantId,
          },
        },
        create: {
          deviceId: dto.deviceId,
          ...data,
        },
        update: data,
      });
    }

    const existing = await this.prisma.deviceSession.findFirst({
      where: { deviceId: dto.deviceId, restaurantId: null },
    });

    if (existing) {
      return this.prisma.deviceSession.update({
        where: { id: existing.id },
        data,
      });
    }

    return this.prisma.deviceSession.create({
      data: {
        deviceId: dto.deviceId,
        ...data,
      },
    });
  }
}
