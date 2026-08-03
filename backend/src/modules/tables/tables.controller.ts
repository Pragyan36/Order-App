import {
  Controller,
  Get,
  Post,
  Patch,
  Delete,
  Param,
  Body,
  Query,
} from '@nestjs/common';
import { ApiTags, ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { TablesService } from './tables.service';
import { CreateTableDto, SplitTableDto, UpdateTableDto } from './dto/table.dto';
import { Public, Roles } from '../../common/decorators/roles.decorator';
import { Role } from '@prisma/client';
import { CurrentUser } from '../../common/decorators/current-user.decorator';

@ApiTags('Tables')
@Controller('tables')
export class TablesController {
  constructor(private tablesService: TablesService) {}

  @ApiBearerAuth()
  @Roles(Role.ADMIN, Role.STAFF)
  @Get()
  @ApiOperation({ summary: 'List tables for restaurant' })
  findAll(
    @CurrentUser('restaurantId') restaurantId: string,
    @Query('branchId') branchId?: string,
  ) {
    return this.tablesService.findAll(restaurantId, branchId);
  }

  @Public()
  @Get('public/restaurant/:restaurantId')
  @ApiOperation({ summary: 'Public table overview for customers' })
  getPublicOverview(@Param('restaurantId') restaurantId: string) {
    return this.tablesService.getPublicOverview(restaurantId);
  }

  @Public()
  @Get('qr/:qrCode')
  @ApiOperation({ summary: 'Get table by QR code (customer scan)' })
  findByQr(@Param('qrCode') qrCode: string) {
    return this.tablesService.findByQrCode(qrCode);
  }

  @ApiBearerAuth()
  @Roles(Role.ADMIN)
  @Post()
  @ApiOperation({ summary: 'Create table' })
  create(
    @CurrentUser('restaurantId') restaurantId: string,
    @Body() dto: CreateTableDto,
  ) {
    return this.tablesService.create(restaurantId, dto);
  }

  @ApiBearerAuth()
  @Roles(Role.ADMIN, Role.STAFF)
  @Patch(':id')
  @ApiOperation({ summary: 'Update table' })
  update(@Param('id') id: string, @Body() dto: UpdateTableDto) {
    return this.tablesService.update(id, dto);
  }

  @ApiBearerAuth()
  @Roles(Role.ADMIN, Role.STAFF)
  @Post(':id/split')
  @ApiOperation({ summary: 'Split table into separate parties' })
  splitTable(@Param('id') id: string, @Body() dto: SplitTableDto) {
    return this.tablesService.splitTable(id, dto);
  }

  @ApiBearerAuth()
  @Roles(Role.ADMIN, Role.STAFF)
  @Post(':id/parties')
  @ApiOperation({ summary: 'Add one more party to a split table' })
  addParty(@Param('id') id: string) {
    return this.tablesService.addParty(id);
  }

  @ApiBearerAuth()
  @Roles(Role.ADMIN, Role.STAFF)
  @Patch('parties/:partyId/close')
  @ApiOperation({ summary: 'Close a table party' })
  closeParty(@Param('partyId') partyId: string) {
    return this.tablesService.closeParty(partyId);
  }

  @ApiBearerAuth()
  @Roles(Role.ADMIN)
  @Delete(':id')
  @ApiOperation({ summary: 'Deactivate table' })
  remove(@Param('id') id: string) {
    return this.tablesService.remove(id);
  }
}
