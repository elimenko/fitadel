import { Controller, Get, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { ZodResponse } from 'nestjs-zod';
import { ApiProblem } from '@fitadel/shared-http';
import { SignedInViewer, type Viewer } from '../auth/viewer';
import {
  FREQUENT_FOODS_MIN_DAYS,
  FREQUENT_FOODS_WINDOW_DAYS,
  FrequentFoodsDto,
  FrequentFoodsQueryDto,
} from './day.dto';
import { FrequentFoodsService } from './frequent-foods.service';

@ApiTags('diary')
@ApiBearerAuth()
@ApiProblem(401, 'No access token, or an invalid or expired one')
@Controller({ path: 'frequent-foods', version: '1' })
export class FrequentFoodsController {
  constructor(private readonly frequent: FrequentFoodsService) {}

  @Get()
  @ZodResponse({
    status: 200,
    type: FrequentFoodsDto,
    description:
      'The foods you logged on the most days in the window, with why each is listed',
  })
  @ApiProblem(
    400,
    'A missing or invalid date, an unknown meal, or a limit outside 1 to 50',
  )
  async list(
    @Query() query: FrequentFoodsQueryDto,
    @SignedInViewer() viewer: Viewer,
  ) {
    return {
      foods: await this.frequent.list(viewer.id, query),
      windowDays: FREQUENT_FOODS_WINDOW_DAYS,
      minDays: FREQUENT_FOODS_MIN_DAYS,
    };
  }
}
