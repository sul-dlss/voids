# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'Attributes extraction' do
  describe '#model_attributes' do
    it 'returns hash of form attributes' do
      form_class = Class.new(Voids::Base) do
        attribute :title, :string
        attribute :content, :string
      end

      form = form_class.new(title: 'hello', content: 'world')

      expect(form.model_attributes).to eq('title' => 'hello', 'content' => 'world')
    end

    it 'excludes associations' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_one :photo
        attribute :title, :string
      end

      form = form_class.new(title: 'test')
      form.build_photo(url: 'https://example.com')

      expect(form.model_attributes.keys).to eq(['title'])
    end

    it 'includes nil values' do
      form_class = Class.new(Voids::Base) do
        attribute :title, :string
        attribute :count, :integer
      end

      form = form_class.new(title: 'test')

      expect(form.model_attributes).to eq('title' => 'test', 'count' => nil)
    end
  end

  describe '#attributes' do
    it 'returns hash with nested attributes' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_one :photo
        attribute :title, :string
      end

      form = form_class.new(title: 'test')
      form.build_photo(url: 'https://example.com')

      expect(form.attributes).to eq(
        'title' => 'test',
        'photo_attributes' => { 'url' => 'https://example.com' }
      )
    end

    it 'includes has_many associations as array' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('ImageForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_many :images
        attribute :title, :string
      end

      form = form_class.new(title: 'test')
      form.images.new(url: 'https://example.com/1.jpg')
      form.images.new(url: 'https://example.com/2.jpg')

      expect(form.attributes).to eq(
        'title' => 'test',
        'images_attributes' => [
          { 'url' => 'https://example.com/1.jpg' },
          { 'url' => 'https://example.com/2.jpg' }
        ]
      )
    end

    it 'recursively converts nested associations' do
      deepest_class = Class.new(Voids::Base) do
        attribute :caption, :string
      end
      stub_const('CaptionForm', deepest_class)

      nested_class = Class.new(Voids::Base) do
        has_one :caption
        attribute :url, :string
      end
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_one :photo
        attribute :title, :string
      end

      form = form_class.new(title: 'test')
      form.build_photo(url: 'https://example.com')
      form.photo.build_caption(caption: 'test caption')

      expect(form.attributes).to eq(
        'title' => 'test',
        'photo_attributes' => {
          'url' => 'https://example.com',
          'caption_attributes' => { 'caption' => 'test caption' }
        }
      )
    end

    it 'omits nil associations' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_one :photo
        attribute :title, :string
      end

      form = form_class.new(title: 'test')

      expect(form.attributes).to eq('title' => 'test')
    end
  end

  describe '#serializable_hash' do
    let(:form_class) do
      Class.new(Voids::Base) do
        attribute :name, :string
        attribute :note, :string
        has_many :items
      end
    end

    before do
      stub_const('ItemForm', Class.new(Voids::Base) { attribute :value, :string })
    end

    it 'returns the attributes, including nested attributes, in the shape `new` accepts' do
      form = form_class.new(name: 'test', items_attributes: [{ value: 'one' }])

      expect(form.serializable_hash).to eq(
        'name' => 'test', 'note' => nil, 'items_attributes' => [{ 'value' => 'one' }]
      )
      expect(form_class.new(form.serializable_hash).items.map(&:value)).to eq(['one'])
    end

    it 'supports only' do
      form = form_class.new(name: 'test', note: 'a note')

      expect(form.serializable_hash(only: %i[name])).to eq('name' => 'test')
    end

    it 'supports except' do
      form = form_class.new(name: 'test', note: 'a note')

      expect(form.serializable_hash(except: %i[note items_attributes])).to eq('name' => 'test')
    end

    it 'serializes to JSON through as_json' do
      form = form_class.new(name: 'test')

      expect(form.as_json).to eq('name' => 'test', 'note' => nil, 'items_attributes' => [])
    end
  end
end
