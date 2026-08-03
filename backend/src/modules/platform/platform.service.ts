import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { OrderStatus, Prisma, Role } from '@prisma/client';
import * as bcrypt from 'bcrypt';
import { randomBytes } from 'crypto';
import { PrismaService } from '../../prisma/prisma.service';
import { CompanySetupDto, CreateProvisionCodeDto } from './dto/platform.dto';

const ACTIVE_DEVICE_WINDOW_MS = 15 * 60 * 1000;

@Injectable()
export class PlatformService {
  constructor(private prisma: PrismaService) {}

  private activeSince() {
    return new Date(Date.now() - ACTIVE_DEVICE_WINDOW_MS);
  }

  private generateCode() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    const segment = (length: number) => {
      const bytes = randomBytes(length);
      return Array.from(bytes, (byte) => alphabet[byte % alphabet.length]).join(
        '',
      );
    };
    return `TRC-${segment(4)}-${segment(4)}`;
  }

  private slugify(value: string) {
    return value
      .toLowerCase()
      .trim()
      .replace(/[^a-z0-9]+/g, '-')
      .replace(/^-+|-+$/g, '')
      .slice(0, 48);
  }

  private async uniqueSlug(base: string) {
    let slug = this.slugify(base) || 'company';
    let suffix = 0;
    while (true) {
      const candidate = suffix === 0 ? slug : `${slug}-${suffix}`;
      const existing = await this.prisma.company.findUnique({
        where: { slug: candidate },
      });
      if (!existing) return candidate;
      suffix += 1;
    }
  }

  private async uniqueCompanyCode(base: string) {
    let code = this.slugify(base).toUpperCase().replace(/-/g, '').slice(0, 8);
    if (!code) code = 'COMPANY';
    let suffix = 0;
    while (true) {
      const candidate = suffix === 0 ? code : `${code}${suffix}`;
      const existing = await this.prisma.company.findUnique({
        where: { code: candidate },
      });
      if (!existing) return candidate;
      suffix += 1;
    }
  }

  async getOverview() {
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    const activeSince = this.activeSince();
    const thirtyDaysAgo = new Date();
    thirtyDaysAgo.setDate(thirtyDaysAgo.getDate() - 30);

    const [
      totalCompanies,
      activeCompanies,
      totalRestaurants,
      activeRestaurants,
      activeDevices,
      todayOrders,
      todayRevenue,
      monthOrders,
      monthRevenue,
      unusedCodes,
      recentCompanies,
    ] = await Promise.all([
      this.prisma.company.count(),
      this.prisma.company.count({ where: { isActive: true } }),
      this.prisma.restaurant.count(),
      this.prisma.restaurant.count({ where: { isActive: true } }),
      this.prisma.deviceSession.count({
        where: { lastSeenAt: { gte: activeSince } },
      }),
      this.prisma.order.count({ where: { createdAt: { gte: today } } }),
      this.prisma.order.aggregate({
        where: {
          createdAt: { gte: today },
          status: { in: [OrderStatus.PAID, OrderStatus.COMPLETED] },
        },
        _sum: { total: true },
      }),
      this.prisma.order.count({ where: { createdAt: { gte: thirtyDaysAgo } } }),
      this.prisma.order.aggregate({
        where: {
          createdAt: { gte: thirtyDaysAgo },
          status: { in: [OrderStatus.PAID, OrderStatus.COMPLETED] },
        },
        _sum: { total: true },
      }),
      this.prisma.companyProvisionCode.count({ where: { usedAt: null } }),
      this.prisma.company.findMany({
        orderBy: { createdAt: 'desc' },
        take: 5,
        include: {
          restaurants: { select: { id: true, name: true, isActive: true } },
          _count: { select: { restaurants: true } },
        },
      }),
    ]);

    return {
      totalCompanies,
      activeCompanies,
      totalRestaurants,
      activeRestaurants,
      activeDevices,
      todayOrders,
      todayRevenue: todayRevenue._sum.total ?? 0,
      monthOrders,
      monthRevenue: monthRevenue._sum.total ?? 0,
      unusedCodes,
      recentCompanies: recentCompanies.map((company) => ({
        id: company.id,
        name: company.name,
        code: company.code,
        isActive: company.isActive,
        isSetupComplete: company._count.restaurants > 0,
        restaurantCount: company._count.restaurants,
        restaurants: company.restaurants,
        createdAt: company.createdAt,
      })),
    };
  }

  async listCompanies() {
    const activeSince = this.activeSince();
    const thirtyDaysAgo = new Date();
    thirtyDaysAgo.setDate(thirtyDaysAgo.getDate() - 30);

    const companies = await this.prisma.company.findMany({
      orderBy: { createdAt: 'desc' },
      include: {
        restaurants: {
          select: { id: true, name: true, slug: true, isActive: true },
        },
        _count: { select: { restaurants: true } },
      },
    });

    const enriched = await Promise.all(
      companies.map(async (company) => {
        const restaurantIds = company.restaurants.map((r) => r.id);
        const [activeDevices, orders30d, revenueAgg] = await Promise.all([
          restaurantIds.length === 0
            ? Promise.resolve(0)
            : this.prisma.deviceSession.count({
                where: {
                  restaurantId: { in: restaurantIds },
                  lastSeenAt: { gte: activeSince },
                },
              }),
          restaurantIds.length === 0
            ? Promise.resolve(0)
            : this.prisma.order.count({
                where: {
                  restaurantId: { in: restaurantIds },
                  createdAt: { gte: thirtyDaysAgo },
                },
              }),
          restaurantIds.length === 0
            ? Promise.resolve(null)
            : this.prisma.order.aggregate({
                where: {
                  restaurantId: { in: restaurantIds },
                  createdAt: { gte: thirtyDaysAgo },
                  status: { in: [OrderStatus.PAID, OrderStatus.COMPLETED] },
                },
                _sum: { total: true },
              }),
        ]);

        return {
          id: company.id,
          name: company.name,
          slug: company.slug,
          code: company.code,
          appName: company.appName,
          packageName: company.packageName,
          launchCode: company.launchCode,
          contactEmail: company.contactEmail,
          contactPhone: company.contactPhone,
          isActive: company.isActive,
          isSetupComplete: company._count.restaurants > 0,
          restaurantCount: company._count.restaurants,
          restaurants: company.restaurants,
          activeDevices,
          orders30d,
          revenue30d: revenueAgg?._sum.total ?? 0,
          apkBuiltAt: company.apkBuiltAt,
          apkFileName: company.apkFileName,
          createdAt: company.createdAt,
        };
      }),
    );

    return enriched;
  }

  async getCompany(id: string) {
    const company = await this.prisma.company.findUnique({
      where: { id },
      include: {
        restaurants: {
          include: {
            _count: {
              select: { users: true, tables: true, orders: true },
            },
          },
        },
      },
    });

    if (!company) {
      throw new NotFoundException('Company not found');
    }

    const activeSince = this.activeSince();
    const thirtyDaysAgo = new Date();
    thirtyDaysAgo.setDate(thirtyDaysAgo.getDate() - 30);

    const restaurants = await Promise.all(
      company.restaurants.map(async (restaurant) => {
        const [activeDevices, orders30d, revenue30d, staffCount] =
          await Promise.all([
            this.prisma.deviceSession.count({
              where: {
                restaurantId: restaurant.id,
                lastSeenAt: { gte: activeSince },
              },
            }),
            this.prisma.order.count({
              where: {
                restaurantId: restaurant.id,
                createdAt: { gte: thirtyDaysAgo },
              },
            }),
            this.prisma.order.aggregate({
              where: {
                restaurantId: restaurant.id,
                createdAt: { gte: thirtyDaysAgo },
                status: { in: [OrderStatus.PAID, OrderStatus.COMPLETED] },
              },
              _sum: { total: true },
            }),
            this.prisma.user.count({
              where: {
                restaurantId: restaurant.id,
                role: { in: [Role.ADMIN, Role.STAFF, Role.KITCHEN] },
                isActive: true,
              },
            }),
          ]);

        return {
          id: restaurant.id,
          name: restaurant.name,
          slug: restaurant.slug,
          isActive: restaurant.isActive,
          activeDevices,
          staffCount,
          tableCount: restaurant._count.tables,
          orders30d,
          revenue30d: revenue30d._sum.total ?? 0,
          totalOrders: restaurant._count.orders,
        };
      }),
    );

    const devices = await this.prisma.deviceSession.findMany({
      where: { companyId: id },
      orderBy: { lastSeenAt: 'desc' },
      take: 50,
      include: {
        user: {
          select: {
            id: true,
            firstName: true,
            lastName: true,
            email: true,
            role: true,
          },
        },
        restaurant: { select: { id: true, name: true } },
      },
    });

    const admin = await this.prisma.user.findFirst({
      where: {
        role: Role.ADMIN,
        isActive: true,
        restaurant: { companyId: id },
      },
      select: {
        id: true,
        email: true,
        firstName: true,
        lastName: true,
      },
      orderBy: { createdAt: 'asc' },
    });

    return {
      id: company.id,
      name: company.name,
      slug: company.slug,
      code: company.code,
      appName: company.appName,
      packageName: company.packageName,
      launchCode: company.launchCode,
      contactEmail: company.contactEmail,
      contactPhone: company.contactPhone,
      isActive: company.isActive,
      isSetupComplete: company.restaurants.length > 0,
      restaurantCount: company.restaurants.length,
      apkBuiltAt: company.apkBuiltAt,
      apkFileName: company.apkFileName,
      createdAt: company.createdAt,
      admin: admin
        ? {
            id: admin.id,
            email: admin.email,
            firstName: admin.firstName,
            lastName: admin.lastName,
          }
        : null,
      restaurants,
      devices: devices.map((device) => ({
        id: device.id,
        deviceId: device.deviceId,
        deviceName: device.deviceName,
        platform: device.platform,
        appVersion: device.appVersion,
        lastSeenAt: device.lastSeenAt,
        isOnline: device.lastSeenAt >= activeSince,
        user: device.user,
        restaurant: device.restaurant,
      })),
    };
  }

  async toggleCompanyActive(id: string) {
    const company = await this.prisma.company.findUnique({ where: { id } });
    if (!company) {
      throw new NotFoundException('Company not found');
    }

    return this.prisma.company.update({
      where: { id },
      data: { isActive: !company.isActive },
      select: {
        id: true,
        name: true,
        isActive: true,
      },
    });
  }

  async listProvisionCodes() {
    return this.prisma.companyProvisionCode.findMany({
      orderBy: { createdAt: 'desc' },
      include: {
        company: { select: { id: true, name: true } },
        createdBy: {
          select: { id: true, firstName: true, lastName: true, email: true },
        },
      },
    });
  }

  async createProvisionCode(dto: CreateProvisionCodeDto, createdById: string) {
    let code = this.generateCode();
    while (await this.prisma.companyProvisionCode.findUnique({ where: { code } })) {
      code = this.generateCode();
    }

    const expiresAt = dto.expiresInDays
      ? new Date(Date.now() + dto.expiresInDays * 24 * 60 * 60 * 1000)
      : null;

    const companyName = dto.companyName.trim();
    const slug = await this.uniqueSlug(companyName);
    const companyCode = await this.uniqueCompanyCode(companyName);
    const packageName = await this.uniquePackageName(slug);
    const shouldProvisionAdmin =
      dto.adminEmail != null && dto.adminEmail.trim() !== '';

    if (shouldProvisionAdmin) {
      const existingUser = await this.prisma.user.findUnique({
        where: { email: dto.adminEmail!.trim() },
      });
      if (existingUser) {
        throw new ConflictException('Admin email is already registered');
      }
    }

    const result = await this.prisma.$transaction(async (tx) => {
      const company = await tx.company.create({
        data: {
          name: companyName,
          slug,
          code: companyCode,
          appName: companyName,
          packageName,
          launchCode: code,
          contactEmail: shouldProvisionAdmin ? dto.adminEmail!.trim() : null,
          isActive: shouldProvisionAdmin,
        },
      });

      const provision = await tx.companyProvisionCode.create({
        data: {
          code,
          companyName,
          maxRestaurants: dto.maxRestaurants ?? 1,
          expiresAt,
          createdById,
          companyId: company.id,
          ...(shouldProvisionAdmin
            ? {
                usedAt: new Date(),
                usedByEmail: dto.adminEmail!.trim(),
              }
            : {}),
        },
        include: {
          company: { select: { id: true, name: true } },
          createdBy: {
            select: { id: true, firstName: true, lastName: true, email: true },
          },
        },
      });

      if (!shouldProvisionAdmin) {
        return { provision, admin: null as null };
      }

      const provisioned = await this.createCompanyAdmin(tx, {
        company,
        restaurantName: dto.restaurantName!.trim(),
        adminEmail: dto.adminEmail!.trim(),
        adminPassword: dto.adminPassword!,
        adminFirstName: dto.adminFirstName!.trim(),
        adminLastName: dto.adminLastName?.trim(),
      });

      return { provision, admin: provisioned.admin };
    });

    return {
      ...result.provision,
      setupComplete: shouldProvisionAdmin,
      admin: result.admin
        ? {
            email: result.admin.email,
            firstName: result.admin.firstName,
            lastName: result.admin.lastName,
          }
        : null,
      adminPassword: shouldProvisionAdmin ? dto.adminPassword : null,
    };
  }

  async setupCompany(dto: CompanySetupDto) {
    const normalizedCode = dto.code.trim().toUpperCase();
    const provision = await this.prisma.companyProvisionCode.findUnique({
      where: { code: normalizedCode },
    });

    if (!provision) {
      throw new NotFoundException('Invalid setup code');
    }
    if (provision.usedAt) {
      throw new BadRequestException('This setup code has already been used');
    }
    if (provision.expiresAt && provision.expiresAt < new Date()) {
      throw new BadRequestException('This setup code has expired');
    }

    const existingUser = await this.prisma.user.findUnique({
      where: { email: dto.adminEmail },
    });
    if (existingUser) {
      throw new ConflictException('Admin email is already registered');
    }

    const companyName = (dto.companyName ?? provision.companyName).trim();

    const result = await this.prisma.$transaction(async (tx) => {
      let company = provision.companyId
        ? await tx.company.findUnique({ where: { id: provision.companyId } })
        : null;

      if (company) {
        company = await tx.company.update({
          where: { id: company.id },
          data: {
            name: companyName,
            appName: companyName,
            contactEmail: dto.adminEmail,
            launchCode: normalizedCode,
            isActive: true,
          },
        });
      } else {
        const slug = await this.uniqueSlug(companyName);
        const companyCode = await this.uniqueCompanyCode(companyName);
        const packageName = await this.uniquePackageName(slug);

        company = await tx.company.create({
          data: {
            name: companyName,
            slug,
            code: companyCode,
            appName: companyName,
            packageName,
            launchCode: normalizedCode,
            contactEmail: dto.adminEmail,
            isActive: true,
          },
        });
      }

      const provisioned = await this.createCompanyAdmin(tx, {
        company,
        restaurantName: dto.restaurantName.trim(),
        adminEmail: dto.adminEmail,
        adminPassword: dto.adminPassword,
        adminFirstName: dto.adminFirstName.trim(),
        adminLastName: dto.adminLastName?.trim(),
      });

      await tx.companyProvisionCode.update({
        where: { id: provision.id },
        data: {
          usedAt: new Date(),
          usedByEmail: dto.adminEmail,
          companyId: company.id,
        },
      });

      return { company, ...provisioned };
    });

    return {
      company: {
        id: result.company.id,
        name: result.company.name,
        code: result.company.code,
        appName: result.company.appName,
        packageName: result.company.packageName,
        launchCode: result.company.launchCode,
      },
      restaurant: {
        id: result.restaurant.id,
        name: result.restaurant.name,
        slug: result.restaurant.slug,
      },
      admin: {
        id: result.admin.id,
        email: result.admin.email,
        firstName: result.admin.firstName,
        lastName: result.admin.lastName,
        role: result.admin.role,
        restaurantId: result.admin.restaurantId,
        branchId: result.admin.branchId,
      },
    };
  }

  private async createCompanyAdmin(
    tx: Prisma.TransactionClient,
    params: {
      company: { id: string };
      restaurantName: string;
      adminEmail: string;
      adminPassword: string;
      adminFirstName: string;
      adminLastName?: string;
    },
  ) {
    const restaurantSlug = await this.uniqueRestaurantSlug(params.restaurantName);
    const passwordHash = await bcrypt.hash(params.adminPassword, 12);

    const restaurant = await tx.restaurant.create({
      data: {
        companyId: params.company.id,
        name: params.restaurantName,
        slug: restaurantSlug,
        email: params.adminEmail,
      },
    });

    const branch = await tx.branch.create({
      data: {
        restaurantId: restaurant.id,
        name: 'Main Branch',
      },
    });

    const admin = await tx.user.create({
      data: {
        email: params.adminEmail,
        passwordHash,
        firstName: params.adminFirstName,
        lastName: params.adminLastName,
        role: Role.ADMIN,
        restaurantId: restaurant.id,
        branchId: branch.id,
      },
    });

    return { restaurant, admin };
  }

  private async uniqueRestaurantSlug(base: string) {
    let slug = this.slugify(base) || 'restaurant';
    let suffix = 0;
    while (true) {
      const candidate = suffix === 0 ? slug : `${slug}-${suffix}`;
      const existing = await this.prisma.restaurant.findUnique({
        where: { slug: candidate },
      });
      if (!existing) return candidate;
      suffix += 1;
    }
  }

  private packageNameFromSlug(slug: string) {
    const safe = slug.replace(/-/g, '');
    return `com.tricore.${safe || 'company'}`;
  }

  private async uniquePackageName(slug: string) {
    let base = this.packageNameFromSlug(slug);
    let suffix = 0;
    while (true) {
      const candidate = suffix === 0 ? base : `${base}${suffix}`;
      const existing = await this.prisma.company.findUnique({
        where: { packageName: candidate },
      });
      if (!existing) return candidate;
      suffix += 1;
    }
  }
}
