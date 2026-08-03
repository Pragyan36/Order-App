import {
  Controller,
  Get,
  Post,
  Patch,
  Param,
  Body,
  Query,
} from '@nestjs/common';
import { ApiTags, ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { OrdersService } from './orders.service';
import { CreateOrderDto, UpdateOrderStatusDto, AddOrderItemsDto } from './dto/order.dto';
import { Roles } from '../../common/decorators/roles.decorator';
import { Role, OrderStatus } from '@prisma/client';
import {
  CurrentUser,
  JwtPayload,
} from '../../common/decorators/current-user.decorator';

@ApiTags('Orders')
@ApiBearerAuth()
@Controller('orders')
export class OrdersController {
  constructor(private ordersService: OrdersService) {}

  @Roles(Role.ADMIN, Role.STAFF, Role.KITCHEN)
  @Get()
  @ApiOperation({ summary: 'List orders for restaurant' })
  findAll(
    @CurrentUser('restaurantId') restaurantId: string,
    @Query('status') status?: OrderStatus,
    @Query('tableId') tableId?: string,
  ) {
    return this.ordersService.findAll(restaurantId, status, tableId);
  }

  @Roles(Role.ADMIN, Role.STAFF, Role.KITCHEN)
  @Get('live')
  @ApiOperation({ summary: 'Get live active orders' })
  findLive(@CurrentUser('restaurantId') restaurantId: string) {
    return this.ordersService.findLive(restaurantId);
  }

  @Roles(Role.KITCHEN, Role.ADMIN)
  @Get('kitchen')
  @ApiOperation({ summary: 'Get kitchen orders' })
  findKitchen(@CurrentUser('restaurantId') restaurantId: string) {
    return this.ordersService.findKitchen(restaurantId);
  }

  @Roles(Role.CUSTOMER, Role.ADMIN, Role.STAFF)
  @Get('my')
  @ApiOperation({ summary: 'Get customer order history' })
  findMyOrders(@CurrentUser('sub') customerId: string) {
    return this.ordersService.findByCustomer(customerId);
  }

  @Roles(Role.ADMIN, Role.STAFF, Role.KITCHEN, Role.CUSTOMER)
  @Get(':id')
  @ApiOperation({ summary: 'Get order by ID' })
  findOne(@Param('id') id: string) {
    return this.ordersService.findOne(id);
  }

  @Roles(Role.CUSTOMER, Role.ADMIN, Role.STAFF)
  @Post()
  @ApiOperation({ summary: 'Place new order' })
  create(@Body() dto: CreateOrderDto, @CurrentUser() user: JwtPayload) {
    return this.ordersService.create(dto, user.sub);
  }

  @Roles(Role.CUSTOMER, Role.ADMIN, Role.STAFF)
  @Patch(':id/items')
  @ApiOperation({ summary: 'Add more items to an open order' })
  addItems(
    @Param('id') id: string,
    @Body() dto: AddOrderItemsDto,
    @CurrentUser() user: JwtPayload,
  ) {
    return this.ordersService.addItems(id, dto, user.sub);
  }

  @Roles(Role.ADMIN, Role.STAFF, Role.KITCHEN)
  @Patch(':id/status')
  @ApiOperation({ summary: 'Update order status' })
  updateStatus(
    @Param('id') id: string,
    @Body() dto: UpdateOrderStatusDto,
    @CurrentUser('sub') staffId: string,
  ) {
    return this.ordersService.updateStatus(id, dto, staffId);
  }
}
