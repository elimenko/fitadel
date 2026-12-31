/**
 * Absolute links to this service's own pages, for emails. Derived from the issuer,
 * which is the service's public URL (the gateway's, behind one) plus `/oidc`, so there
 * is no second URL to keep in sync.
 */
export class PublicUrl {
  private readonly base: URL;

  constructor(issuer: string) {
    // http://host/prefix/oidc → http://host/prefix/
    this.base = new URL('../', issuer.endsWith('/') ? issuer : `${issuer}/`);
  }

  /**
   * A secret goes in the fragment (`#name=value`), never in the query: browsers don't send
   * the fragment, so it reaches no server, proxy or log on the way.
   */
  link(
    path: string,
    values: {
      query?: Record<string, string>;
      fragment?: Record<string, string>;
    } = {},
  ): string {
    const url = new URL(path, this.base);
    url.search = new URLSearchParams(values.query).toString();
    url.hash = new URLSearchParams(values.fragment).toString();
    return url.href;
  }
}
