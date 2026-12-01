require "site/view/controller"
require "site/import"

module Site
  module Views
    class Blog::Tegatana < View::Controller
      configure do |config|
        config.template = "blog/tegatana"
      end
    end
  end
end
