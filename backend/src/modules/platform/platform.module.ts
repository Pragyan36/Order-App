import { Module } from '@nestjs/common';
import { PlatformController } from './platform.controller';
import { PlatformBuildService } from './platform-build.service';
import { PlatformService } from './platform.service';

@Module({
  controllers: [PlatformController],
  providers: [PlatformService, PlatformBuildService],
})
export class PlatformModule {}
