# frozen_string_literal: true

require 'active_model'
require 'active_support/concern'
require 'active_support/core_ext/string/inflections'
require 'active_support/core_ext/array/extract_options'
require 'active_support/core_ext/object/blank'
require 'active_support/core_ext/object/json'
require 'zeitwerk'

# Autoload gem internals. Voids::FormSerializer depends on ActiveJob, so it is loaded only on request
# (`require 'voids/form_serializer'`).
loader = Zeitwerk::Loader.for_gem
loader.ignore("#{__dir__}/voids/form_serializer.rb")
loader.setup

# Top-level module
module Voids
  # Custom exception wrapper
  class Error < StandardError; end
end
