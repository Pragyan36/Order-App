import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsEmail,
  IsInt,
  IsNotEmpty,
  IsOptional,
  IsString,
  Min,
  MinLength,
  ValidateIf,
} from 'class-validator';

export class CreateProvisionCodeDto {
  @ApiProperty({ example: 'Acme Restaurants Pvt Ltd' })
  @IsString()
  @IsNotEmpty()
  companyName: string;

  @ApiPropertyOptional({ default: 1 })
  @IsOptional()
  @IsInt()
  @Min(1)
  maxRestaurants?: number;

  @ApiPropertyOptional({ description: 'Days until code expires' })
  @IsOptional()
  @IsInt()
  @Min(1)
  expiresInDays?: number;

  @ApiPropertyOptional({ example: 'Downtown Bistro' })
  @ValidateIf((dto: CreateProvisionCodeDto) => dto.adminEmail != null && dto.adminEmail !== '')
  @IsString()
  @IsNotEmpty()
  restaurantName?: string;

  @ApiPropertyOptional({ example: 'owner@company.com' })
  @ValidateIf((dto: CreateProvisionCodeDto) => dto.adminEmail != null && dto.adminEmail !== '')
  @IsEmail()
  adminEmail?: string;

  @ApiPropertyOptional({ minLength: 6 })
  @ValidateIf((dto: CreateProvisionCodeDto) => dto.adminEmail != null && dto.adminEmail !== '')
  @IsString()
  @MinLength(6)
  adminPassword?: string;

  @ApiPropertyOptional()
  @ValidateIf((dto: CreateProvisionCodeDto) => dto.adminEmail != null && dto.adminEmail !== '')
  @IsString()
  @IsNotEmpty()
  adminFirstName?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  adminLastName?: string;
}

export class CompanySetupDto {
  @ApiProperty({ example: 'TRC-A1B2-C3D4' })
  @IsString()
  @IsNotEmpty()
  code: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  companyName?: string;

  @ApiProperty({ example: 'Downtown Bistro' })
  @IsString()
  @IsNotEmpty()
  restaurantName: string;

  @ApiProperty({ example: 'owner@company.com' })
  @IsEmail()
  adminEmail: string;

  @ApiProperty({ minLength: 6 })
  @IsString()
  @MinLength(6)
  adminPassword: string;

  @ApiProperty()
  @IsString()
  @IsNotEmpty()
  adminFirstName: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  adminLastName?: string;
}

export class BuildApkByCodeDto {
  @ApiProperty({ example: 'TRC-A1B2-C3D4' })
  @IsString()
  @IsNotEmpty()
  code: string;
}
