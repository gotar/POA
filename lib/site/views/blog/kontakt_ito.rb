require "site/view/controller"
require "site/import"

module Site
  module Views
    class Blog::KontaktIto < View::Controller
      configure do |config|
        config.template = "blog/kontakt_ito"
      end
    end
  end
end
