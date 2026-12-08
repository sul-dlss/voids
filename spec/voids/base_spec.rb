# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Voids::Base do
  describe '.attribute' do
    it 'defines an attribute with a type' do
      form_class = Class.new(described_class) do
        attribute :title, :string
      end

      form = form_class.new(title: 'hello')

      expect(form.title).to eq('hello')
    end

    it 'supports default values' do
      form_class = Class.new(described_class) do
        attribute :status, :string, default: 'draft'
      end

      form = form_class.new

      expect(form.status).to eq('draft')
    end

    it 'supports default values from proc' do
      form_class = Class.new(described_class) do
        attribute :timestamp, :datetime, default: -> { Time.new(2025, 1, 1) }
      end

      form = form_class.new

      expect(form.timestamp).to eq(Time.new(2025, 1, 1))
    end
  end

  describe '#initialize' do
    it 'accepts a hash of attributes' do
      form_class = Class.new(described_class) do
        attribute :title, :string
        attribute :count, :integer
      end

      form = form_class.new(title: 'test', count: 5)

      expect(form.title).to eq('test')
    end

    it 'accepts an empty hash' do
      form_class = Class.new(described_class)

      form = form_class.new({})

      expect(form).to be_a(described_class)
    end
  end

  describe '#assign_attributes' do
    it 'raises ActiveModel::UnknownAttributeError for an unknown attribute, as ActiveModel does' do
      form_class = Class.new(described_class) { attribute :title, :string }

      expect { form_class.new(title: 'ok', nope: 'x') }
        .to raise_error(ActiveModel::UnknownAttributeError, /nope/)
      expect { form_class.new(things_attributes: [{}]) }
        .to raise_error(ActiveModel::UnknownAttributeError, /things_attributes/)
    end

    it 'assigns multiple attributes' do
      form_class = Class.new(described_class) do
        attribute :title, :string
        attribute :content, :string
      end

      form = form_class.new
      form.assign_attributes(title: 'new title', content: 'new content')

      expect(form.title).to eq('new title')
    end

    it 'handles nested attributes with _attributes suffix' do
      nested_class = Class.new(described_class) do
        attribute :url, :string
      end
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(described_class) do
        has_one :photo
        attribute :title, :string
      end

      form = form_class.new
      form.assign_attributes(photo_attributes: { url: 'https://example.com' })

      expect(form.photo.url).to eq('https://example.com')
    end

    it 'assigns keyword attributes alongside changes_applied' do
      form_class = Class.new(described_class) do
        attribute :title, :string
      end

      form = form_class.new
      form.assign_attributes(title: 'new title', changes_applied: false)

      expect(form.title).to eq('new title')
    end

    it 'raises when attributes are passed both positionally and as keywords' do
      form_class = Class.new(described_class) do
        attribute :title, :string
        attribute :content, :string
      end

      form = form_class.new

      expect { form.assign_attributes({ title: 'new title' }, content: 'new content') }
        .to raise_error(ArgumentError, 'pass attributes either positionally or as keywords, not both')
    end
  end

  describe '.from_model' do
    it 'creates new instance from model' do
      model = Struct.new(:title, :content).new('model title', 'model content')

      form_class = Class.new(described_class) do
        attribute :title, :string
        attribute :content, :string
      end

      form = form_class.from_model(model)

      expect(form.title).to eq('model title')
    end
  end

  describe '#from_model' do
    it 'copies matching attributes from model' do
      model = Struct.new(:title, :content).new('model title', 'model content')

      form_class = Class.new(described_class) do
        attribute :title, :string
        attribute :content, :string
      end

      form = form_class.new
      form.from_model(model)

      expect(form.title).to eq('model title')
    end

    it 'returns self for chaining' do
      model = Struct.new(:title).new('title')

      form_class = Class.new(described_class) do
        attribute :title, :string
      end

      form = form_class.new
      result = form.from_model(model)

      expect(result).to eq(form)
    end

    it 'ignores attributes not defined on form' do
      model = Struct.new(:title, :extra).new('title', 'extra')

      form_class = Class.new(described_class) do
        attribute :title, :string
      end

      form = form_class.new
      form.from_model(model)

      expect(form.title).to eq('title')
    end

    it 'handles nil model' do
      form_class = Class.new(described_class) do
        attribute :title, :string
      end

      form = form_class.new
      form.from_model(nil)

      expect(form.title).to be_nil
    end

    it 'assigns has_one associations from model' do
      model_photo = Struct.new(:url).new('https://example.com/photo.jpg')
      model = Struct.new(:title, :photo).new('test', model_photo)

      photo_form_class = Class.new(described_class) do
        attribute :url, :string
      end
      stub_const('PhotoForm', photo_form_class)

      form_class = Class.new(described_class) do
        has_one :photo
        attribute :title, :string
      end

      form = form_class.new
      form.from_model(model)

      expect(form.photo.url).to eq('https://example.com/photo.jpg')
    end

    it 'assigns has_many associations from model' do
      model_image1 = Struct.new(:url).new('https://example.com/1.jpg')
      model_image2 = Struct.new(:url).new('https://example.com/2.jpg')
      model = Struct.new(:title, :images).new('test', [model_image1, model_image2])

      image_form_class = Class.new(described_class) do
        attribute :url, :string
      end
      stub_const('ImageForm', image_form_class)

      form_class = Class.new(described_class) do
        has_many :images
        attribute :title, :string
      end

      form = form_class.new
      form.from_model(model)

      expect(form.images.count).to eq(2)
    end
  end

  describe '#persisted?' do
    it 'returns false when id is not present' do
      form_class = Class.new(described_class) do
        attribute :id, :integer
      end

      form = form_class.new

      expect(form.persisted?).to be(false)
    end

    it 'returns true when id is present' do
      form_class = Class.new(described_class) do
        attribute :id, :integer
      end

      form = form_class.new(id: 123)

      expect(form.persisted?).to be(true)
    end

    it 'returns false when id attribute is not defined' do
      form_class = Class.new(described_class)

      form = form_class.new

      expect(form.persisted?).to be(false)
    end
  end

  describe '#to_key' do
    it 'returns nil when not persisted' do
      form_class = Class.new(described_class) do
        attribute :id, :integer
      end

      form = form_class.new

      expect(form.to_key).to be_nil
    end

    it 'returns array with id when persisted' do
      form_class = Class.new(described_class) do
        attribute :id, :integer
      end

      form = form_class.new(id: 456)

      expect(form.to_key).to eq([456])
    end
  end

  describe '#to_param' do
    it 'returns nil when not persisted' do
      form_class = Class.new(described_class) do
        attribute :id, :integer
      end

      form = form_class.new

      expect(form.to_param).to be_nil
    end

    it 'returns id as string when persisted' do
      form_class = Class.new(described_class) do
        attribute :id, :integer
      end

      form = form_class.new(id: 789)

      expect(form.to_param).to eq('789')
    end
  end

  describe '#to_model' do
    it 'returns self' do
      form_class = Class.new(described_class)

      form = form_class.new

      expect(form.to_model).to eq(form)
    end
  end

  describe '#empty?' do
    it 'returns true when all attributes are blank' do
      form_class = Class.new(described_class) do
        attribute :title, :string
        attribute :count, :integer
      end

      form = form_class.new

      expect(form.empty?).to be(true)
    end

    it 'returns false when any attribute is present' do
      form_class = Class.new(described_class) do
        attribute :title, :string
        attribute :count, :integer
      end

      form = form_class.new(title: 'present')

      expect(form.empty?).to be(false)
    end
  end

  describe '#valid?' do
    it 'returns true when all validations pass' do
      form_class = Class.new(described_class) do
        attribute :title, :string
        validates :title, presence: true
      end

      form = form_class.new(title: 'present')

      expect(form.valid?).to be(true)
    end

    it 'returns false when validations fail' do
      form_class = Class.new(described_class) do
        attribute :title, :string
        validates :title, presence: true
      end

      form = form_class.new

      expect(form.valid?).to be(false)
    end

    it 'validates nested has_one forms' do
      nested_class = Class.new(described_class) do
        attribute :url, :string
        validates :url, presence: true
      end
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(described_class) do
        has_one :photo
        attribute :title, :string
      end
      stub_const('PhotoWrapperForm', form_class)

      form = form_class.new(title: 'test')
      form.build_photo

      expect(form.valid?).to be(false)
    end

    it 'validates nested has_many forms' do
      nested_class = Class.new(described_class) do
        attribute :url, :string
        validates :url, presence: true
      end
      stub_const('ImageForm', nested_class)

      form_class = Class.new(described_class) do
        has_many :images
        attribute :title, :string
      end
      stub_const('ImageGalleryForm', form_class)

      form = form_class.new(title: 'test')
      form.images.new

      expect(form.valid?).to be(false)
      expect(form.errors.messages.keys).to contain_exactly(:'images[0].url')
      expect(form.errors[:images]).to be_empty
    end

    it 'includes nested form errors in parent errors' do
      nested_class = Class.new(described_class) do
        attribute :url, :string
        validates :url, presence: true
      end
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(described_class) do
        has_one :photo
        attribute :title, :string
      end
      stub_const('PhotoWrapperForm', form_class)

      form = form_class.new(title: 'test')
      form.build_photo
      form.valid?

      expect(form.errors.messages.keys).to contain_exactly(:'photo.url')
      expect(form.errors[:photo]).to be_empty
    end

    it 'includes nested form errors in parent even when parent has errors' do
      nested_class = Class.new(described_class) do
        attribute :url, :string
        validates :url, presence: true
      end
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(described_class) do
        has_one :photo
        attribute :title, :string
        validates :title, presence: true
      end
      stub_const('ImageForm', form_class)

      form = form_class.new
      form.build_photo
      form.valid?

      expect(form.errors.messages.keys).to contain_exactly(:title, :'photo.url')
      expect(form.errors[:photo]).to be_empty
    end

    it 'passes the validation context to nested forms' do
      nested_class = Class.new(described_class) do
        attribute :url, :string
        validates :url, presence: true
        validates :url, format: { with: /\Ahttps:.+/, message: 'must be HTTPS' }, on: :final_setup
      end
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(described_class) do
        has_one :photo
        attribute :title, :string
        validates :title, presence: true
      end
      stub_const('ImageForm', form_class)

      form = form_class.new(title: 'Summer in Sicily')
      form.build_photo(url: 'http://myspace.com/sicily-photos')
      form.valid?(:final_setup)

      expect(form.errors.messages.keys).to contain_exactly(:'photo.url')
      expect(form.errors[:photo]).to be_empty
    end

    it 'validates each nested form exactly once' do
      validation_counts = Hash.new(0)
      nested_class = Class.new(described_class) do
        attribute :url, :string
        validate do
          validation_counts[url] += 1
          errors.add(:url, :blank) if url.blank?
        end
      end
      stub_const('ImageForm', nested_class)

      form_class = Class.new(described_class) do
        has_many :images
        attribute :title, :string
      end
      stub_const('ImageGalleryForm', form_class)

      form = form_class.new(title: 'test')
      %w[first second].each { |url| form.images.new(url:) }
      form.images.new(url: '')
      form.images.new(url: 'fourth')
      form.valid?

      expect(validation_counts).to eq({ 'first' => 1, 'second' => 1, '' => 1, 'fourth' => 1 })
    end
  end
end
