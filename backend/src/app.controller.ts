import { Controller, Get } from '@nestjs/common';
import { ApiTags, ApiOperation } from '@nestjs/swagger';
import { Public } from './common/decorators/roles.decorator';

@ApiTags('Root')
@Controller()
export class AppController {
  @Public()
  @Get()
  @ApiOperation({ summary: 'API root — service info' })
  root() {
    return {
      name: 'OrderPlace API',
      version: '1.0.0',
      status: 'running',
      documentation: '/api/docs',
      apiBase: '/api/v1',
      endpoints: {
        restaurants: '/api/v1/restaurants',
        auth: '/api/v1/auth/login',
        tables: '/api/v1/tables',
        orders: '/api/v1/orders',
      },
    };
  }

  @Public()
  @Get('health')
  @ApiOperation({ summary: 'Health check' })
  health() {
    return { status: 'ok', timestamp: new Date().toISOString() };
  }
}
