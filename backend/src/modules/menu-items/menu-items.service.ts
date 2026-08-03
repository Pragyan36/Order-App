import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';
import { CreateMenuItemDto, UpdateMenuItemDto, BulkCreateMenuItemsDto } from './dto/menu-item.dto';

@Injectable()
export class MenuItemsService {
  constructor(private prisma: PrismaService) {}

  findAll(restaurantId: string, categoryId?: string, search?: string) {
    return this.prisma.menuItem.findMany({
      where: {
        restaurantId,
        isAvailable: true,
        ...(categoryId && { categoryId }),
        ...(search && {
          OR: [
            { name: { contains: search, mode: 'insensitive' } },
            { description: { contains: search, mode: 'insensitive' } },
          ],
        }),
      },
      include: {
        category: true,
        variants: { where: { isActive: true } },
      },
      orderBy: [{ isFeatured: 'desc' }, { sortOrder: 'asc' }, { name: 'asc' }],
    });
  }

  findAllForAdmin(restaurantId: string) {
    return this.prisma.menuItem.findMany({
      where: { restaurantId },
      include: {
        category: true,
        variants: { where: { isActive: true } },
      },
      orderBy: [{ isFeatured: 'desc' }, { sortOrder: 'asc' }, { name: 'asc' }],
    });
  }

  async findOne(id: string) {
    const item = await this.prisma.menuItem.findUnique({
      where: { id },
      include: {
        category: true,
        variants: { where: { isActive: true } },
      },
    });

    if (!item) {
      throw new NotFoundException('Menu item not found');
    }

    return item;
  }

  async create(restaurantId: string, dto: CreateMenuItemDto) {
    const { variants, ...data } = dto;

    return this.prisma.menuItem.create({
      data: {
        ...data,
        restaurantId,
        variants: variants?.length
          ? { create: variants }
          : undefined,
      },
      include: { variants: true, category: true },
    });
  }

  update(id: string, dto: UpdateMenuItemDto) {
    return this.prisma.menuItem.update({
      where: { id },
      data: dto,
      include: { variants: true, category: true },
    });
  }

  remove(id: string) {
    return this.prisma.menuItem.update({
      where: { id },
      data: { isAvailable: false },
    });
  }

  async createBulk(restaurantId: string, items: BulkCreateMenuItemsDto['items']) {
    const categoryCache = new Map<string, string>();
    const created: Awaited<ReturnType<typeof this.prisma.menuItem.create>>[] = [];
    const errors: { row: number; message: string }[] = [];

    for (let index = 0; index < items.length; index++) {
      const row = items[index];
      const rowNumber = index + 2;

      try {
        const categoryName = row.category?.trim();
        const itemName = row.name?.trim();

        if (!categoryName || !itemName) {
          errors.push({ row: rowNumber, message: 'Category and name are required' });
          continue;
        }

        const cacheKey = categoryName.toLowerCase();
        let categoryId = categoryCache.get(cacheKey);

        if (!categoryId) {
          let category = await this.prisma.category.findFirst({
            where: {
              restaurantId,
              isActive: true,
              name: { equals: categoryName, mode: 'insensitive' },
            },
          });

          if (!category) {
            category = await this.prisma.category.create({
              data: { name: categoryName, restaurantId },
            });
          }

          categoryId = category.id;
          categoryCache.set(cacheKey, categoryId);
        }

        const item = await this.prisma.menuItem.create({
          data: {
            restaurantId,
            categoryId,
            name: itemName,
            price: row.price,
            description: row.description?.trim() || undefined,
            image: row.image?.trim() || undefined,
            isVegetarian: row.isVegetarian ?? false,
          },
          include: { category: true, variants: true },
        });

        created.push(item);
      } catch (error) {
        const message =
          error instanceof Error ? error.message : 'Failed to import row';
        errors.push({ row: rowNumber, message });
      }
    }

    return {
      created: created.length,
      failed: errors.length,
      errors,
      items: created,
    };
  }
}
