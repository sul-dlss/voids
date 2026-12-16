# frozen_string_literal: true

require 'spec_helper'
require 'active_job'
require 'voids/form_serializer'

RSpec.describe Voids::FormSerializer do
  before do
    stub_const('PostForm', Class.new(Voids::Base) do
      attribute :title, :string
      attribute :published_on, :date
      attribute :tags, array: true, default: -> { [] }
      has_many :images
      has_one :author
    end)
    stub_const('SpecialPostForm', Class.new(PostForm))
    stub_const('ImageForm', Class.new(Voids::Base) { attribute :url, :string })
    stub_const('AuthorForm', Class.new(Voids::Base) { attribute :name, :string })
  end

  let(:form) do
    PostForm.new(title: 'Hello', published_on: Date.new(2026, 12, 4), tags: %w[a b],
                 images_attributes: [{ url: 'a.jpg' }], author_attributes: { name: 'Ada' })
  end

  # Through ActiveJob argument serialization and JSON, as when a job is enqueued and performed.
  def roundtrip(object, serializer: described_class)
    ActiveJob::Serializers.add_serializers(serializer)
    serialized = JSON.parse(ActiveJob::Arguments.serialize([object]).to_json)
    ActiveJob::Arguments.deserialize(serialized).first
  end

  it 'serializes Voids forms' do
    expect(described_class.serialize?(form)).to be(true)
    expect(described_class.serialize?(Object.new)).to be(false)
  end

  it 'deserializes the same form class with the same attributes, nested ones included' do
    deserialized = roundtrip(form)

    expect(deserialized).to be_an_instance_of(PostForm)
    expect(deserialized.attributes).to eq(form.attributes)
  end

  it 'keeps the types of values that attribute types would not recast' do
    stub_const('LooseForm', Class.new(Voids::Base) do
      attribute :dates, array: true
      attribute :settings
    end)
    loose = LooseForm.new(dates: [Date.new(2026, 1, 1), nil], settings: { 'since' => Date.new(2025, 1, 1) })

    deserialized = roundtrip(loose)

    expect(deserialized.dates).to eq([Date.new(2026, 1, 1), nil])
    expect(deserialized.settings['since']).to eq(Date.new(2025, 1, 1))
  end

  context 'with a job enqueued in the format apps used before this serializer' do
    let(:app_serializer) { Class.new(described_class) }

    before { stub_const('FormSerializer', app_serializer) }

    it 'deserializes a class stored as a name' do
      payload = { '_aj_serialized' => 'FormSerializer', 'attributes' => { 'title' => 'Hello' }, 'class' => 'PostForm' }

      expect(ActiveJob::Arguments.deserialize([payload]).first).to have_attributes(class: PostForm, title: 'Hello')
    end

    it 'deserializes a class stored by ActiveJob as a module' do
      payload = { '_aj_serialized' => 'FormSerializer', 'attributes' => { 'title' => 'Hello' },
                  'class' => { '_aj_serialized' => 'ActiveJob::Serializers::ModuleSerializer', 'value' => 'PostForm' } }

      expect(ActiveJob::Arguments.deserialize([payload]).first).to have_attributes(class: PostForm, title: 'Hello')
    end
  end

  it 'deserializes subclasses as themselves' do
    expect(roundtrip(SpecialPostForm.new(title: 'Hi'))).to be_an_instance_of(SpecialPostForm)
  end

  context 'with a subclass that customizes what is serialized' do
    let(:serializer) do
      Class.new(described_class) do
        def klass
          SpecialPostForm
        end

        private

        def serializable_attributes(form)
          super.merge('title' => form.title.upcase)
        end
      end
    end

    before { stub_const('SpecialPostFormSerializer', serializer) }

    it 'serializes only its own class, with its own attributes' do
      expect(serializer.serialize?(form)).to be(false)
      expect(roundtrip(SpecialPostForm.new(title: 'Hi'), serializer:).title).to eq('HI')
    end
  end
end
