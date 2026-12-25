import { Module } from '@nestjs/common';
import { CatalogModule } from '../catalog/catalog.module';
import { EventsModule } from '../events/events.module';
import { GoalModule } from '../goal/goal.module';
import { IdempotencyModule } from '../idempotency/idempotency.module';
import { PrismaModule } from '../prisma/prisma.module';
import { DayController, EntryController } from './day.controller';
import { EntryService } from './entry.service';
import { FrequentFoodsController } from './frequent-foods.controller';
import { FrequentFoodsService } from './frequent-foods.service';
import { RecentFoodsController } from './recent-foods.controller';
import { RecentFoodsService } from './recent-foods.service';

@Module({
  imports: [
    PrismaModule,
    GoalModule,
    CatalogModule,
    IdempotencyModule,
    EventsModule,
  ],
  controllers: [
    DayController,
    EntryController,
    RecentFoodsController,
    FrequentFoodsController,
  ],
  providers: [EntryService, RecentFoodsService, FrequentFoodsService],
})
export class DayModule {}
