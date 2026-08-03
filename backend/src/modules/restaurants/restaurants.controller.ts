import { Controller, Get, Post, Patch, Param, Body, Query, NotFoundException } from '@nestjs/common';
import { ApiTags, ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { Role } from '@prisma/client';
import { RestaurantsService } from './restaurants.service';
import {
  CreateRestaurantDto,
  UpdateRestaurantDto,
} from './dto/restaurant.dto';
import { Public, Roles } from '../../common/decorators/roles.decorator';
import { CurrentUser } from '../../common/decorators/current-user.decorator';

@ApiTags('Restaurants')
@Controller('restaurants')
export class RestaurantsController {
  constructor(private restaurantsService: RestaurantsService) {}

  @ApiBearerAuth()
  @Roles(Role.ADMIN, Role.STAFF, Role.KITCHEN)
  @Get('mine')
  @ApiOperation({ summary: 'Get restaurant linked to the logged-in account' })
  async findMine(@CurrentUser('restaurantId') restaurantId?: string) {
    if (!restaurantId) {
      throw new NotFoundException('No restaurant linked to your account');
    }
    return this.restaurantsService.findOne(restaurantId);
  }

  @Public()
  @Get()
  @ApiOperation({ summary: 'List active restaurants' })
  findAll(@Query('companyCode') companyCode?: string) {
    return this.restaurantsService.findAll({ companyCode });
  }

  @Public()
  @Get('slug/:slug')
  @ApiOperation({ summary: 'Get restaurant by slug' })
  findBySlug(@Param('slug') slug: string) {
    return this.restaurantsService.findBySlug(slug);
  }

  @Public()
  @Get(':id')
  @ApiOperation({ summary: 'Get restaurant by ID' })
  findOne(@Param('id') id: string) {
    return this.restaurantsService.findOne(id);
  }

  @ApiBearerAuth()
  @Roles(Role.ADMIN)
  @Post()
  @ApiOperation({ summary: 'Create restaurant' })
  create(@Body() dto: CreateRestaurantDto) {
    return this.restaurantsService.create(dto);
  }

  @ApiBearerAuth()
  @Roles(Role.ADMIN)
  @Patch(':id')
  @ApiOperation({ summary: 'Update restaurant' })
  update(@Param('id') id: string, @Body() dto: UpdateRestaurantDto) {
    return this.restaurantsService.update(id, dto);
  }
}
