# frozen_string_literal: true

require "site/view/controller"

module Site
  module Views
    class Event2027 < View::Controller
      configure do |config|
        config.template = "wydarzenia/2027"
      end
    end
  end
end
