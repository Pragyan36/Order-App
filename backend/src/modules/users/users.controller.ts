import {
  Controller,
  Get,
  Post,
  Patch,
  Delete,
  Param,
  Body,
} from '@nestjs/common';
import { ApiTags, ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { UsersService } from './users.service';
import { CreateStaffDto, UpdateProfileDto } from './dto/user.dto';
import { Roles } from '../../common/decorators/roles.decorator';
import { Role } from '@prisma/client';
import { CurrentUser } from '../../common/decorators/current-user.decorator';

@ApiTags('Users')
@ApiBearerAuth()
@Controller('users')
export class UsersController {
  constructor(private usersService: UsersService) {}

  @Get('profile')
  @ApiOperation({ summary: 'Get current user profile' })
  getProfile(@CurrentUser('sub') userId: string) {
    return this.usersService.getProfile(userId);
  }

  @Patch('profile')
  @ApiOperation({ summary: 'Update current user profile' })
  updateProfile(
    @CurrentUser('sub') userId: string,
    @Body() dto: UpdateProfileDto,
  ) {
    return this.usersService.updateProfile(userId, dto);
  }

  @Roles(Role.ADMIN)
  @Get('staff')
  @ApiOperation({ summary: 'List staff members' })
  findStaff(@CurrentUser('restaurantId') restaurantId: string) {
    return this.usersService.findStaff(restaurantId);
  }

  @Roles(Role.ADMIN)
  @Post('staff')
  @ApiOperation({ summary: 'Create staff member' })
  createStaff(
    @CurrentUser('restaurantId') restaurantId: string,
    @Body() dto: CreateStaffDto,
  ) {
    return this.usersService.createStaff(restaurantId, dto);
  }

  @Roles(Role.ADMIN)
  @Delete('staff/:id')
  @ApiOperation({ summary: 'Deactivate staff member' })
  deactivateStaff(@Param('id') id: string) {
    return this.usersService.deactivateStaff(id);
  }
}
