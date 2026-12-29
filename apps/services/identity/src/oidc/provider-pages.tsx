import type { KoaContextWithOIDC } from 'oidc-provider';
import type { ReactElement } from 'react';
import { ErrorPage, NoticePage, SignOutPage } from '../interaction/pages';
import { toHtml } from '../interaction/render';

type Context = Pick<KoaContextWithOIDC, 'set' | 'body'>;

function send(ctx: Context, page: ReactElement) {
  const { headers, body } = toHtml(page);
  ctx.set(headers);
  ctx.body = body;
}

/**
 * The pages oidc-provider shows by itself, under /oidc. Its own versions are a starting
 * point for development: they load a font from Google, which tells Google who signs out.
 */
export const providerPages = {
  /** An error with no app to send it to, such as an unknown client */
  renderError(
    ctx: Context,
    out: { error: string; error_description?: string },
  ) {
    send(
      ctx,
      <ErrorPage
        message="Go back to the app and try again."
        detail={[out.error, out.error_description].filter(Boolean).join(': ')}
      />,
    );
  },

  /**
   * Without the "No, stay signed in" of the original: it would still end the app's
   * access. Someone who changes their mind closes the page.
   */
  logoutSource(ctx: Context, form: string) {
    send(ctx, <SignOutPage form={form} />);
  },

  postLogoutSuccessSource(ctx: Context) {
    send(
      ctx,
      <NoticePage title="You're signed out" icon="done">
        <p>You can close this page.</p>
      </NoticePage>,
    );
  },
};
