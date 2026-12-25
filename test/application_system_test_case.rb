require "test_helper"

# Chrome 158+ rejects Capybara 3.40's Storage.clearDataForOrigin origin "*".
# This only intercepts that call, so it becomes a no-op once Capybara stops sending it.
Capybara::Selenium::Driver::ChromeDriver.prepend(Module.new do
  private

  def execute_cdp(cmd, params = {})
    return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

    types = params[:storageTypes].to_s.split(",")
    super("Network.clearBrowserCookies") if types.delete("cookies")

    origin = Capybara.current_session.server&.base_url
    super(cmd, params.merge(origin: origin, storageTypes: types.join(","))) if origin && types.any?
  end
end)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ]
end
