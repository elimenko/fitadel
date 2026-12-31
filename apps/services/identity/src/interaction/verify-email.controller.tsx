import { Body, Controller, Get, Post, Query, Req, Res } from '@nestjs/common';
import type { Request, Response } from 'express';
import { z } from 'zod';
import { RegistrationService } from '../account/registration.service';
import { type Language, languageFor } from '../language/language';
import { ConfirmEmailPage, NoticePage } from './pages';
import { renderPage } from './render';
import { LINK_TOKEN_SCRIPT_HASH } from './scripts';

/** 32 random bytes in base64url; anything else can't be one of our tokens */
const confirmForm = z.object({ token: z.string().regex(/^[\w-]{43}$/) });

/**
 * The link in the verification email: /verify-email?lang=ru#token=…. It works in any
 * browser (often another device), so unlike the sign-in pages it needs no interaction
 * cookie: the token is the proof. The server only ever sees the token in the POST body.
 */
@Controller('verify-email')
export class VerifyEmailController {
  constructor(private readonly registrations: RegistrationService) {}

  @Get()
  show(
    @Req() req: Request,
    @Res() res: Response,
    @Query('lang') lang: unknown,
  ) {
    renderPage(res, 200, languageFor(req, lang), <ConfirmEmailPage />, {
      scriptHash: LINK_TOKEN_SCRIPT_HASH,
    });
  }

  @Post()
  async confirm(
    @Req() req: Request,
    @Res() res: Response,
    @Query('lang') lang: unknown,
    @Body() body: unknown,
  ) {
    const language = languageFor(req, lang);
    const form = confirmForm.safeParse(body);
    if (!form.success) return expired(res, language);

    const result = await this.registrations.confirm(form.data.token);
    if (result.status === 'invalid') return expired(res, language);
    renderPage(
      res,
      200,
      language,
      <NoticePage icon="done" about={result.status} />,
    );
  }
}

function expired(res: Response, language: Language) {
  renderPage(
    res,
    400,
    language,
    <NoticePage icon="problem" about="registration_link_expired" />,
  );
}
