import { Controller, Get } from '@nestjs/common';
import { ApiTags, ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { DashboardService } from './dashboard.service';
import { Roles } from '../../common/decorators/roles.decorator';
import { Role } from '@prisma/client';
import { CurrentUser } from '../../common/decorators/current-user.decorator';

@ApiTags('Dashboard')
@ApiBearerAuth()
@Controller('dashboard')
export class DashboardController {
  constructor(private dashboardService: DashboardService) {}

  @Roles(Role.ADMIN, Role.STAFF)
  @Get('stats')
  @ApiOperation({ summary: 'Get dashboard statistics' })
  getStats(@CurrentUser('restaurantId') restaurantId: string) {
    return this.dashboardService.getStats(restaurantId);
  }

  @Roles(Role.ADMIN)
  @Get('reports')
  @ApiOperation({ summary: 'Get sales and order reports' })
  getReports(@CurrentUser('restaurantId') restaurantId: string) {
    return this.dashboardService.getReports(restaurantId);
  }
}
