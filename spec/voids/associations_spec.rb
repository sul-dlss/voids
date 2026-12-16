# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Voids::Associations do
  describe '.has_one' do
    it 'defines a reader method' do
      nested_class = Class.new(Voids::Base)
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_one :photo
      end

      form = form_class.new

      expect(form).to respond_to(:photo)
    end

    it 'defines a setter method' do
      nested_class = Class.new(Voids::Base)
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_one :photo
      end

      form = form_class.new

      expect(form).to respond_to(:photo=)
    end

    it 'defines a build method' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_one :photo
      end

      form = form_class.new

      expect(form).to respond_to(:build_photo)
    end

    it 'infers class name from association name' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('CoverPhotoForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_one :cover_photo
      end

      form = form_class.new
      photo = form.build_cover_photo(url: 'test')

      expect(photo).to be_a(CoverPhotoForm)
    end

    it 'accepts explicit class_name option' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('CustomForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_one :photo, class_name: 'CustomForm'
      end

      form = form_class.new
      photo = form.build_photo(url: 'test')

      expect(photo).to be_a(CustomForm)
    end

    it 'builds associated form with attributes' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_one :photo
      end

      form = form_class.new
      photo = form.build_photo(url: 'https://example.com')

      expect(photo.url).to eq('https://example.com')
    end

    it 'sets the built form on the association' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_one :photo
      end

      form = form_class.new
      form.build_photo(url: 'https://example.com')

      expect(form.photo.url).to eq('https://example.com')
    end
  end

  describe '.has_many' do
    it 'defines a reader method' do
      nested_class = Class.new(Voids::Base)
      stub_const('ImageForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_many :images
      end

      form = form_class.new

      expect(form).to respond_to(:images)
    end

    it 'defines a setter method' do
      nested_class = Class.new(Voids::Base)
      stub_const('ImageForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_many :images
      end

      form = form_class.new

      expect(form).to respond_to(:images=)
    end

    it 'returns an association proxy' do
      nested_class = Class.new(Voids::Base)
      stub_const('ImageForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_many :images
      end

      form = form_class.new

      expect(form.images).to be_a(Voids::AssociationProxy)
    end

    it 'infers class name from singular association name' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('ImageForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_many :images
      end

      form = form_class.new
      image = form.images.new(url: 'test')

      expect(image).to be_a(ImageForm)
    end

    it 'accepts explicit class_name option' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('CustomForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_many :items, class_name: 'CustomForm'
      end

      form = form_class.new
      item = form.items.new(url: 'test')

      expect(item).to be_a(CustomForm)
    end

    it 'replaces records in existing association proxy when assigned an array' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('ImageForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_many :images
      end

      original = ImageForm.new(url: 'https://example.com/old')
      replacement = ImageForm.new(url: 'https://example.com/new')
      form = form_class.new
      proxy = form.images
      proxy << original

      form.images = [replacement]

      expect(form.images).to be(proxy)
      expect(form.images.to_a).to eq([replacement])
    end
  end

  describe 'declaring several associations in one call' do
    before do
      stub_const('ImageForm', Class.new(Voids::Base) { attribute :url, :string })
      stub_const('TagForm', Class.new(Voids::Base) { attribute :name, :string })
      stub_const('PhotoForm', Class.new(Voids::Base) { attribute :url, :string })
      stub_const('AuthorForm', Class.new(Voids::Base) { attribute :name, :string })
    end

    it 'declares each has_many with the shared options' do
      form_class = Class.new(Voids::Base) do
        has_many :images, :tags, reject_if: ->(attributes) { attributes.values.all?(&:blank?) }
      end

      form = form_class.new(images_attributes: [{ url: 'a.jpg' }, { url: '' }],
                            tags_attributes: [{ name: '' }, { name: 'ruby' }])

      expect(form.images.map(&:url)).to eq(['a.jpg'])
      expect(form.tags.map(&:name)).to eq(['ruby'])
    end

    it 'declares each has_one' do
      form_class = Class.new(Voids::Base) do
        has_one :photo, :author
      end

      form = form_class.new(photo_attributes: { url: 'a.jpg' }, author_attributes: { name: 'Ada' })

      expect(form.photo.url).to eq('a.jpg')
      expect(form.author.name).to eq('Ada')
    end

    it 'rejects class_name for more than one association' do
      expect do
        Class.new(Voids::Base) { has_many :images, :tags, class_name: 'ImageForm' }
      end.to raise_error(ArgumentError, /class_name/)
    end
  end
end
