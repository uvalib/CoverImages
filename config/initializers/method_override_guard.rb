# Mitigation for CVE-2026-132825 ("Ruby2Shell", GHSA-34m4-m9fh-gqp5).
#
# Ruby 2.7 has a heap overflow when changing the case of strings in
# single-byte encodings such as ISO-8859-1. Rack::MethodOverride calls
# #upcase on the `_method` form field, and Rack's multipart parser gives that
# field whatever charset the sender declares, so an unauthenticated POST to any
# URL can reach the bug. This guard runs first and rejects any `_method` value
# (or X-HTTP-Method-Override header) that is not a short ASCII method name.
#
# Remove this file once the app runs on Ruby 3.3.14+, 3.4.13+ or 4.0.10+.
class MethodOverrideGuard
  ALLOWED = /\A[A-Za-z]{0,10}\z/

  def initialize(app)
    @app = app
  end

  def call(env)
    if env['REQUEST_METHOD'] == 'POST'
      value = begin
        Rack::Request.new(env).POST['_method']
      rescue StandardError
        nil
      end
      [value, env['HTTP_X_HTTP_METHOD_OVERRIDE']].each do |v|
        next unless v.is_a?(String)
        return [400, { 'Content-Type' => 'text/plain' }, ['Bad request']] unless v.b.match?(ALLOWED)
      end
    end
    @app.call(env)
  end
end

Rails.application.config.middleware.insert_before Rack::MethodOverride, MethodOverrideGuard
