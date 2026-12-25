import { Controller, Get, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { ZodResponse } from 'nestjs-zod';
import { ApiProblem } from '@fitadel/shared-http';
import { SignedInViewer, type Viewer } from '../auth/viewer';
import { RecentFoodsDto, RecentFoodsQueryDto } from './day.dto';
import { RecentFoodsService } from './recent-foods.service';

@ApiTags('diary')
@ApiBearerAuth()
@ApiProblem(401, 'No access token, or an invalid or expired one')
@Controller({ path: 'recent-foods', version: '1' })
export class RecentFoodsController {
  constructor(private readonly recent: RecentFoodsService) {}

  @Get()
  @ZodResponse({
    status: 200,
    type: RecentFoodsDto,
    description: 'Your recently logged foods, newest first',
  })
  @ApiProblem(400, 'Unknown meal, or a limit outside 1 to 50')
  async list(
    @Query() query: RecentFoodsQueryDto,
    @SignedInViewer() viewer: Viewer,
  ) {
    return { entries: await this.recent.list(viewer.id, query) };
  }
}
