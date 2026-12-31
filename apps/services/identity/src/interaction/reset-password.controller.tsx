import { Body, Controller, Get, Post, Query, Req, Res } from '@nestjs/common';
import type { Request, Response } from 'express';
import { z } from 'zod';
import { PasswordResetService } from '../account/password-reset.service';
import {
  PASSWORD_MAX_LENGTH,
  PasswordPolicy,
} from '../account/password-policy';
import { type Language, languageFor } from '../language/language';
import { NoticePage, ResetPasswordPage } from './pages';
import { renderPage } from './render';
import { LINK_TOKEN_SCRIPT_HASH } from './scripts';

const resetForm = z.object({
  /** 32 random bytes in base64url; anything else can't be one of our tokens */
  token: z.string().regex(/^[\w-]{43}$/),
  // Length rules are PasswordPolicy's; this only bounds the input
  password: z.string().max(PASSWORD_MAX_LENGTH * 4),
});

/**
 * The link in the reset email: /reset-password?lang=ru#token=…. Like the verification link
 * it works in any browser, and the server only sees the token in the POST body.
 */
@Controller('reset-password')
export class ResetPasswordController {
  constructor(
    private readonly resets: PasswordResetService,
    private readonly passwords: PasswordPolicy,
  ) {}

  @Get()
  show(
    @Req() req: Request,
    @Res() res: Response,
    @Query('lang') lang: unknown,
  ) {
    renderPage(res, 200, languageFor(req, lang), <ResetPasswordPage />, {
      scriptHash: LINK_TOKEN_SCRIPT_HASH,
    });
  }

  @Post()
  async reset(
    @Req() req: Request,
    @Res() res: Response,
    @Query('lang') lang: unknown,
    @Body() body: unknown,
  ) {
    const language = languageFor(req, lang);
    const form = resetForm.safeParse(body);
    if (!form.success) return expired(res, language);
    const { token, password } = form.data;

    // Before the breach check and the hash: a bad token costs one query
    if (!(await this.resets.isValid(token))) return expired(res, language);

    const problem = await this.passwords.check(password);
    if (problem) {
      // The token goes back in the page body, so the user can try another password
      return renderPage(
        res,
        400,
        language,
        <ResetPasswordPage token={token} error={problem} />,
        { scriptHash: LINK_TOKEN_SCRIPT_HASH },
      );
    }

    const result = await this.resets.reset(token, password, language);
    if (result.status === 'invalid') return expired(res, language);
    renderPage(
      res,
      200,
      language,
      <NoticePage icon="done" about="password_changed" />,
    );
  }
}

function expired(res: Response, language: Language) {
  renderPage(
    res,
    400,
    language,
    <NoticePage icon="problem" about="reset_link_expired" />,
  );
}
