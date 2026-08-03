import { Body, Controller, Post, Req } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Role } from '@prisma/client';
import { Roles } from '../../common/decorators/roles.decorator';
import { DevicesService } from './devices.service';
import { DeviceHeartbeatDto } from './dto/device.dto';

@ApiTags('Devices')
@ApiBearerAuth()
@Controller('devices')
export class DevicesController {
  constructor(private devicesService: DevicesService) {}

  @Roles(Role.ADMIN, Role.STAFF, Role.KITCHEN)
  @Post('heartbeat')
  @ApiOperation({ summary: 'Register or refresh active device session' })
  heartbeat(@Body() dto: DeviceHeartbeatDto, @Req() req: { user: any }) {
    return this.devicesService.heartbeat(dto, req.user);
  }
}
