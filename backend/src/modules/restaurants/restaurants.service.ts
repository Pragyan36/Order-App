import { Injectable, NotFoundException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import {
  CreateRestaurantDto,
  UpdateRestaurantDto,
} from './dto/restaurant.dto';

@Injectable()
export class RestaurantsService {
  constructor(private prisma: PrismaService) {}

  findAll(options?: { companyCode?: string; restaurantId?: string }) {
    const where: Prisma.RestaurantWhereInput = { isActive: true };

    if (options?.restaurantId) {
      where.id = options.restaurantId;
    } else if (options?.companyCode?.trim()) {
      const code = options.companyCode.trim().toUpperCase();
      where.company = {
        OR: [{ code }, { launchCode: code }],
      };
    }

    return this.prisma.restaurant.findMany({
      where,
      include: { branches: { where: { isActive: true } } },
      orderBy: { name: 'asc' },
    });
  }

  async findOne(id: string) {
    const restaurant = await this.prisma.restaurant.findUnique({
      where: { id },
      include: {
        branches: true,
        categories: { where: { isActive: true }, orderBy: { sortOrder: 'asc' } },
      },
    });

    if (!restaurant) {
      throw new NotFoundException('Restaurant not found');
    }

    return restaurant;
  }

  findBySlug(slug: string) {
    return this.prisma.restaurant.findUnique({
      where: { slug },
      include: {
        branches: { where: { isActive: true } },
        categories: { where: { isActive: true }, orderBy: { sortOrder: 'asc' } },
      },
    });
  }

  create(dto: CreateRestaurantDto) {
    return this.prisma.restaurant.create({ data: dto });
  }

  update(id: string, dto: UpdateRestaurantDto) {
    return this.prisma.restaurant.update({ where: { id }, data: dto });
  }
}
