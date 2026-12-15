require "site/view/controller"
require "site/import"

module Site
  module Views
    class Blog::AikixPrzyklejenie < View::Controller
      configure do |config|
        config.template = "blog/aikix_przyklejenie"
      end
    end
  end
end
