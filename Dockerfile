# Reactive Resume, the official image pinned to a release. The wrapper checks the Railway
# setup, creates the owner's account on a loopback-only port before the public port opens,
# keeps public sign-up closed, and shows a page that says what to fix instead of a crash loop.
FROM ghcr.io/reactive-resume/reactive-resume:v6.1.2

COPY --chmod=0755 railway-entrypoint.sh /usr/local/bin/railway-entrypoint.sh
COPY railway/ /railway/

# Railway's edge and healthcheck connect from 100.64.0.0/10: trust X-Forwarded-For only from
# there, so IP-based limits (sign-in, PDF export) see each visitor instead of the edge.
ENV TRUSTED_PROXIES=100.64.0.0/10

ENTRYPOINT ["railway-entrypoint.sh"]
CMD []
