import type { Request, Response } from 'express';
import type Provider from 'oidc-provider';
import { languageFor } from '../language/language';
import { ErrorPage } from './pages';
import { renderPage } from './render';

/**
 * The sign-in this browser is in the middle of, with the language of its pages: an app says
 * its own when it starts one (`ui_locales`), and the engine keeps it. Undefined after telling
 * the person that it's over: expired, finished, or begun in another browser, where its cookie
 * is missing.
 */
export async function currentSignIn(
  provider: Provider,
  req: Request,
  res: Response,
) {
  try {
    const { uid, prompt, params, session } = await provider.interactionDetails(
      req,
      res,
    );
    const language = languageFor(req, params.ui_locales);
    return { uid, prompt, params, session, language };
  } catch {
    renderPage(res, 400, languageFor(req), <ErrorPage reason="expired" />);
    return undefined;
  }
}

export type CurrentSignIn = NonNullable<
  Awaited<ReturnType<typeof currentSignIn>>
>;
