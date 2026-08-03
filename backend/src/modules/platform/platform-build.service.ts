import {
  BadRequestException,
  Injectable,
  Logger,
  NotFoundException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { execFile } from 'child_process';
import * as fs from 'fs';
import * as path from 'path';
import { promisify } from 'util';
import { PrismaService } from '../../prisma/prisma.service';

const execFileAsync = promisify(execFile);

@Injectable()
export class PlatformBuildService {
  private readonly logger = new Logger(PlatformBuildService.name);
  private readonly building = new Set<string>();

  constructor(
    private prisma: PrismaService,
    private configService: ConfigService,
  ) {}

  private get apkStorageDir() {
    return path.join(process.cwd(), 'storage', 'apks');
  }

  private get flutterProjectDir() {
    return path.resolve(
      process.cwd(),
      this.configService.get(
        'FLUTTER_PROJECT_PATH',
        '../frontend/orderplace_app',
      ),
    );
  }

  private get apiBaseUrl() {
    return this.configService.get(
      'APK_API_BASE_URL',
      'http://10.0.2.2:3000/api/v1',
    );
  }

  private get socketUrl() {
    return this.configService.get(
      'APK_SOCKET_URL',
      'http://10.0.2.2:3000/orders',
    );
  }

  async getApkPreview(code: string) {
    const normalized = code.trim().toUpperCase();

    const company =
      (await this.prisma.company.findFirst({
        where: {
          OR: [{ code: normalized }, { launchCode: normalized }],
        },
      })) ??
      (await this.prisma.company.findFirst({
        where: {
          provisionCodes: { some: { code: normalized } },
        },
      }));

    if (!company) {
      const provision = await this.prisma.companyProvisionCode.findUnique({
        where: { code: normalized },
      });

      if (!provision) {
        throw new NotFoundException('Launch code not found');
      }

      return {
        readyToBuild: false,
        message:
          'Company must finish setup first. Share this code with your client to create their order app.',
        launchCode: provision.code,
        suggestedAppName: provision.companyName,
        companyName: provision.companyName,
        isUsed: provision.usedAt != null,
      };
    }

    const apkPath = company.apkFileName
      ? path.join(this.apkStorageDir, company.apkFileName)
      : null;

    return {
      readyToBuild: true,
      companyId: company.id,
      companyName: company.name,
      appName: company.appName ?? company.name,
      packageName: company.packageName,
      launchCode: company.launchCode ?? company.code,
      companyCode: company.code,
      apkReady: apkPath != null && fs.existsSync(apkPath),
      apkBuiltAt: company.apkBuiltAt,
      apkFileName: company.apkFileName,
      isBuilding: this.building.has(company.id),
    };
  }

  async buildApkForCompany(companyId: string) {
    if (this.building.has(companyId)) {
      throw new BadRequestException('APK build already in progress for this company');
    }

    const company = await this.prisma.company.findUnique({
      where: { id: companyId },
    });

    if (!company) {
      throw new NotFoundException('Company not found');
    }

    if (!company.packageName || !company.appName) {
      throw new BadRequestException('Company app configuration is incomplete');
    }

    this.building.add(companyId);

    try {
      fs.mkdirSync(this.apkStorageDir, { recursive: true });

      const scriptPath = path.join(process.cwd(), 'scripts', 'build-company-apk.ps1');
      if (!fs.existsSync(scriptPath)) {
        throw new BadRequestException('APK build script is missing on the server');
      }

      const outputFileName = `${company.slug}.apk`;
      const outputPath = path.join(this.apkStorageDir, outputFileName);

      this.logger.log(
        `Building APK for ${company.name} (${company.packageName})`,
      );

      await execFileAsync(
        'powershell',
        [
          '-ExecutionPolicy',
          'Bypass',
          '-File',
          scriptPath,
          '-AppName',
          company.appName,
          '-PackageName',
          company.packageName,
          '-CompanyId',
          company.id,
          '-CompanyCode',
          company.code,
          '-LaunchCode',
          company.launchCode ?? company.code,
          '-ApiBaseUrl',
          this.apiBaseUrl,
          '-SocketUrl',
          this.socketUrl,
          '-FlutterProjectDir',
          this.flutterProjectDir,
          '-OutputPath',
          outputPath,
        ],
        {
          timeout: 15 * 60 * 1000,
          maxBuffer: 20 * 1024 * 1024,
        },
      );

      if (!fs.existsSync(outputPath)) {
        throw new BadRequestException('APK build finished but output file was not found');
      }

      await this.prisma.company.update({
        where: { id: companyId },
        data: {
          apkBuiltAt: new Date(),
          apkFileName: outputFileName,
        },
      });

      return {
        companyId,
        appName: company.appName,
        packageName: company.packageName,
        apkFileName: outputFileName,
        apkBuiltAt: new Date(),
      };
    } catch (error) {
      this.logger.error(`APK build failed for ${companyId}`, error as Error);
      const message =
        error instanceof Error ? error.message : 'APK build failed';
      throw new BadRequestException(message);
    } finally {
      this.building.delete(companyId);
    }
  }

  async buildApkByCode(code: string) {
    const preview = await this.getApkPreview(code);
    if (!preview.readyToBuild || !preview.companyId) {
      throw new BadRequestException(
        preview.message ?? 'Company app is not ready to build yet',
      );
    }
    return this.buildApkForCompany(preview.companyId);
  }

  getApkFilePath(companyId: string) {
    const company = this.prisma.company.findUnique({ where: { id: companyId } });
    return company.then((record) => {
      if (!record?.apkFileName) {
        throw new NotFoundException('APK has not been built yet');
      }
      const filePath = path.join(this.apkStorageDir, record.apkFileName);
      if (!fs.existsSync(filePath)) {
        throw new NotFoundException('APK file is missing on the server');
      }
      return { filePath, fileName: record.apkFileName, appName: record.appName };
    });
  }
}
