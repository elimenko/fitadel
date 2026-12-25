import { Module } from '@nestjs/common';
import { CatalogModule } from '../catalog/catalog.module';
import { EventsModule } from '../events/events.module';
import { GoalModule } from '../goal/goal.module';
import { IdempotencyModule } from '../idempotency/idempotency.module';
import { PrismaModule } from '../prisma/prisma.module';
import { DayController, EntryController } from './day.controller';
import { EntryService } from './entry.service';
import { RecentFoodsService } from './recent-foods.service';

@Module({
  imports: [
    PrismaModule,
    GoalModule,
    CatalogModule,
    IdempotencyModule,
    EventsModule,
  ],
  controllers: [DayController, EntryController],
  providers: [EntryService, RecentFoodsService],
})
export class DayModule {}
