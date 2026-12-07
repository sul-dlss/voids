# frozen_string_literal: true

require 'spec_helper'
require 'action_controller'

RSpec.describe Voids::PermittedParams do
  before do
    stub_const('WidgetForm', Class.new(Voids::Base) do
      include Voids::PermittedParams

      attribute :name, :string
      has_many :parts
    end)
    stub_const('PartForm', Class.new(Voids::Base) do
      include Voids::PermittedParams

      attribute :label, :string
    end)
    stub_const('InternalForm', Class.new(Voids::Base) { attribute :secret, :string })
    stub_const('GadgetForm', Class.new(Voids::Base) do
      include Voids::PermittedParams

      attribute :druid, :string
      attribute :title, :string
      attribute :tags, array: true, default: -> { [] }
      has_many :widgets
      has_one :internal

      def self.immutable_attributes
        [:druid]
      end
    end)
  end

  def params(hash)
    ActionController::Parameters.new(hash)
  end

  describe '.permitted_params' do
    it 'lists editable attributes, array attributes, and nested forms recursively' do
      expect(GadgetForm.permitted_params).to eq(
        [:title, { tags: [] }, { widgets_attributes: [:name, { parts_attributes: [:label] }] }]
      )
    end

    it 'leaves out immutable attributes and nested forms that do not permit params' do
      expect(GadgetForm.permitted_params.to_s).not_to include('druid', 'internal')
    end
  end

  describe '.immutable_attributes' do
    it 'is empty by default' do
      expect(WidgetForm.immutable_attributes).to eq([])
    end
  end

  describe '.params_from' do
    it 'permits the form params, including indexed nested attributes as fields_for submits them' do
      form_params = GadgetForm.params_from(
        params(gadget: { title: 'A', druid: 'druid:x', other: 'y',
                         widgets_attributes: { '0' => { name: 'W', parts_attributes: { '0' => { label: 'L' } } } } })
      )

      expect(form_params.to_h).to eq(
        'title' => 'A',
        'widgets_attributes' => { '0' => { 'name' => 'W', 'parts_attributes' => { '0' => { 'label' => 'L' } } } }
      )
    end

    it 'returns empty params when the form params are absent' do
      expect(GadgetForm.params_from(params({})).to_h).to eq({})
    end

    it 'raises ParameterMissing when required form params are absent' do
      expect { GadgetForm.params_from(params({}), required: true) }
        .to raise_error(ActionController::ParameterMissing)
    end

    it 'raises ParameterMissing when the form params are not a hash' do
      [true, false].each do |required|
        expect { GadgetForm.params_from(params(gadget: 'invalid'), required:) }
          .to raise_error(ActionController::ParameterMissing)
        expect { GadgetForm.params_from(params(gadget: %w[invalid]), required:) }
          .to raise_error(ActionController::ParameterMissing)
      end
    end
  end
end
