# frozen_string_literal: true

# Logs the Poli Page retries and failures the gem publishes through
# ActiveSupport::Notifications.

ActiveSupport::Notifications.subscribe("poli_page.retry") do |event|
  Rails.logger.warn(
    "PoliPage retry #{event.payload[:attempt]} in #{event.payload[:delay_ms]}ms: " \
    "#{event.payload[:reason].code}"
  )
end

ActiveSupport::Notifications.subscribe("poli_page.error") do |event|
  error = event.payload[:error]
  Rails.logger.error("PoliPage failed: #{error.code} (#{error.request_id})")
end
