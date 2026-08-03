import {
  Body,
  Controller,
  Get,
  Param,
  Patch,
  Post,
  Res,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Role } from '@prisma/client';
import { Response } from 'express';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { Public, Roles } from '../../common/decorators/roles.decorator';
import {
  BuildApkByCodeDto,
  CompanySetupDto,
  CreateProvisionCodeDto,
} from './dto/platform.dto';
import { PlatformBuildService } from './platform-build.service';
import { PlatformService } from './platform.service';

@ApiTags('Platform')
@Controller('platform')
export class PlatformController {
  constructor(
    private platformService: PlatformService,
    private platformBuildService: PlatformBuildService,
  ) {}

  @Roles(Role.SUPER_ADMIN)
  @ApiBearerAuth()
  @Get('overview')
  @ApiOperation({ summary: 'Tricore platform overview' })
  getOverview() {
    return this.platformService.getOverview();
  }

  @Roles(Role.SUPER_ADMIN)
  @ApiBearerAuth()
  @Get('companies')
  @ApiOperation({ summary: 'List all client companies' })
  listCompanies() {
    return this.platformService.listCompanies();
  }

  @Roles(Role.SUPER_ADMIN)
  @ApiBearerAuth()
  @Get('companies/:id')
  @ApiOperation({ summary: 'Company detail with restaurants and devices' })
  getCompany(@Param('id') id: string) {
    return this.platformService.getCompany(id);
  }

  @Roles(Role.SUPER_ADMIN)
  @ApiBearerAuth()
  @Patch('companies/:id/toggle-active')
  @ApiOperation({ summary: 'Enable or disable a company' })
  toggleCompany(@Param('id') id: string) {
    return this.platformService.toggleCompanyActive(id);
  }

  @Roles(Role.SUPER_ADMIN)
  @ApiBearerAuth()
  @Get('apk-preview/:code')
  @ApiOperation({ summary: 'Preview company app build from launch code' })
  getApkPreview(@Param('code') code: string) {
    return this.platformBuildService.getApkPreview(code);
  }

  @Roles(Role.SUPER_ADMIN)
  @ApiBearerAuth()
  @Post('build-apk')
  @ApiOperation({ summary: 'Build APK from launch code' })
  buildApkByCode(@Body() dto: BuildApkByCodeDto) {
    return this.platformBuildService.buildApkByCode(dto.code);
  }

  @Roles(Role.SUPER_ADMIN)
  @ApiBearerAuth()
  @Post('companies/:id/build-apk')
  @ApiOperation({ summary: 'Build branded APK for a company' })
  buildCompanyApk(@Param('id') id: string) {
    return this.platformBuildService.buildApkForCompany(id);
  }

  @Roles(Role.SUPER_ADMIN)
  @ApiBearerAuth()
  @Get('companies/:id/apk')
  @ApiOperation({ summary: 'Download company APK' })
  async downloadApk(@Param('id') id: string, @Res() res: Response) {
    const file = await this.platformBuildService.getApkFilePath(id);
    return res.download(file.filePath, file.fileName);
  }

  @Roles(Role.SUPER_ADMIN)
  @ApiBearerAuth()
  @Get('codes')
  @ApiOperation({ summary: 'List company setup codes' })
  listCodes() {
    return this.platformService.listProvisionCodes();
  }

  @Roles(Role.SUPER_ADMIN)
  @ApiBearerAuth()
  @Post('codes')
  @ApiOperation({ summary: 'Generate a unique company setup code' })
  createCode(
    @Body() dto: CreateProvisionCodeDto,
    @CurrentUser('sub') userId: string,
  ) {
    return this.platformService.createProvisionCode(dto, userId);
  }

  @Public()
  @Post('setup')
  @ApiOperation({ summary: 'Redeem setup code and create company app' })
  setupCompany(@Body() dto: CompanySetupDto) {
    return this.platformService.setupCompany(dto);
  }
}
