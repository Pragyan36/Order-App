import { Module, forwardRef } from '@nestjs/common';
import { OrdersService } from './orders.service';
import { OrdersController } from './orders.controller';
import { GatewayModule } from '../../gateway/gateway.module';
import { TablesModule } from '../tables/tables.module';

@Module({
  imports: [forwardRef(() => GatewayModule), TablesModule],
  controllers: [OrdersController],
  providers: [OrdersService],
  exports: [OrdersService],
})
export class OrdersModule {}
