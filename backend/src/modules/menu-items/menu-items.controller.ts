import {
  Controller,
  Get,
  Post,
  Patch,
  Delete,
  Param,
  Body,
  Query,
  ForbiddenException,
} from '@nestjs/common';
import { ApiTags, ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { MenuItemsService } from './menu-items.service';
import { CreateMenuItemDto, UpdateMenuItemDto, BulkCreateMenuItemsDto } from './dto/menu-item.dto';
import { Public, Roles } from '../../common/decorators/roles.decorator';
import { Role } from '@prisma/client';
import { CurrentUser } from '../../common/decorators/current-user.decorator';

@ApiTags('Menu Items')
@Controller('menu-items')
export class MenuItemsController {
  constructor(private menuItemsService: MenuItemsService) {}

  @Public()
  @Get('restaurant/:restaurantId')
  @ApiOperation({ summary: 'List menu items' })
  findAll(
    @Param('restaurantId') restaurantId: string,
    @Query('categoryId') categoryId?: string,
    @Query('search') search?: string,
  ) {
    return this.menuItemsService.findAll(restaurantId, categoryId, search);
  }

  @ApiBearerAuth()
  @Roles(Role.ADMIN)
  @Get('restaurant/:restaurantId/manage')
  @ApiOperation({ summary: 'List all menu items for admin management' })
  findAllForAdmin(
    @Param('restaurantId') restaurantId: string,
    @CurrentUser('restaurantId') userRestaurantId: string,
  ) {
    if (restaurantId !== userRestaurantId) {
      throw new ForbiddenException('You can only manage your own restaurant menu');
    }
    return this.menuItemsService.findAllForAdmin(restaurantId);
  }

  @Public()
  @Get(':id')
  @ApiOperation({ summary: 'Get menu item details' })
  findOne(@Param('id') id: string) {
    return this.menuItemsService.findOne(id);
  }

  @ApiBearerAuth()
  @Roles(Role.ADMIN)
  @Post('bulk')
  @ApiOperation({ summary: 'Bulk import menu items from spreadsheet rows' })
  createBulk(
    @CurrentUser('restaurantId') restaurantId: string,
    @Body() dto: BulkCreateMenuItemsDto,
  ) {
    return this.menuItemsService.createBulk(restaurantId, dto.items);
  }

  @ApiBearerAuth()
  @Roles(Role.ADMIN)
  @Post()
  create(
    @CurrentUser('restaurantId') restaurantId: string,
    @Body() dto: CreateMenuItemDto,
  ) {
    return this.menuItemsService.create(restaurantId, dto);
  }

  @ApiBearerAuth()
  @Roles(Role.ADMIN)
  @Patch(':id')
  update(@Param('id') id: string, @Body() dto: UpdateMenuItemDto) {
    return this.menuItemsService.update(id, dto);
  }

  @ApiBearerAuth()
  @Roles(Role.ADMIN)
  @Delete(':id')
  remove(@Param('id') id: string) {
    return this.menuItemsService.remove(id);
  }
}
