# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Voids::NestedAttributes do
  describe 'nested attributes for has_one' do
    it 'assigns attributes to existing association' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_one :photo
      end

      form = form_class.new
      form.build_photo
      form.photo_attributes = { url: 'https://example.com' }

      expect(form.photo.url).to eq('https://example.com')
    end

    it 'creates association if not present' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_one :photo
      end

      form = form_class.new
      form.photo_attributes = { url: 'https://example.com' }

      expect(form.photo.url).to eq('https://example.com')
    end

    it 'works through initialization' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_one :photo
        attribute :title, :string
      end

      form = form_class.new(
        title: 'test',
        photo_attributes: { url: 'https://example.com' }
      )

      expect(form.photo.url).to eq('https://example.com')
    end

    it 'handles blank attributes' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_one :photo
      end

      form = form_class.new
      form.photo_attributes = nil

      expect(form.photo).to be_nil
    end
  end

  describe 'nested attributes for has_many' do
    it 'creates multiple associated forms from array' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('ImageForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_many :images
      end

      form = form_class.new
      form.images_attributes = [
        { url: 'https://example.com/1.jpg' },
        { url: 'https://example.com/2.jpg' }
      ]

      expect(form.images.count).to eq(2)
    end

    it 'creates multiple associated forms from hash' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('ImageForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_many :images
      end

      form = form_class.new
      form.images_attributes = {
        '0' => { url: 'https://example.com/1.jpg' },
        '1' => { url: 'https://example.com/2.jpg' }
      }

      expect(form.images.count).to eq(2)
    end

    it 'works through initialization' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('ImageForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_many :images
        attribute :title, :string
      end

      form = form_class.new(
        title: 'test',
        images_attributes: [
          { url: 'https://example.com/1.jpg' },
          { url: 'https://example.com/2.jpg' }
        ]
      )

      expect(form.images.count).to eq(2)
    end

    it 'handles blank attributes' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('ImageForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_many :images
      end

      form = form_class.new
      form.images_attributes = nil

      expect(form.images.count).to eq(0)
    end

    it 'supports reject_if option' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('ImageForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_many :images, reject_if: ->(attrs) { attrs[:url].blank? }
      end

      form = form_class.new
      form.images_attributes = [
        { url: 'https://example.com/1.jpg' },
        { url: '' },
        { url: 'https://example.com/2.jpg' }
      ]

      expect(form.images.count).to eq(2)
    end

    it 'supports reject_if with symbol' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('ImageForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_many :images, reject_if: :reject_blank_url

        def reject_blank_url(attrs)
          attrs[:url].blank?
        end
      end

      form = form_class.new
      form.images_attributes = [
        { url: 'https://example.com/1.jpg' },
        { url: '' }
      ]

      expect(form.images.count).to eq(1)
    end
  end

  describe 'allow_destroy for has_one' do
    it 'marks association for destruction when allow_destroy is true' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_one :photo, allow_destroy: true
      end

      form = form_class.new
      form.build_photo(url: 'https://example.com')
      form.photo_attributes = { _destroy: true }

      expect(form.photo.marked_for_destruction?).to be true
    end

    it 'does not mark for destruction when allow_destroy is false' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_one :photo
      end

      form = form_class.new
      form.build_photo(url: 'https://example.com')
      form.photo_attributes = { _destroy: true }

      expect(form.photo.marked_for_destruction?).to be false
    end

    it 'handles string values for _destroy' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_one :photo, allow_destroy: true
      end

      form = form_class.new
      form.build_photo(url: 'https://example.com')
      form.photo_attributes = { _destroy: '1' }

      expect(form.photo.marked_for_destruction?).to be true
    end

    it 'includes _destroy in attributes when marked for destruction' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('PhotoForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_one :photo, allow_destroy: true
      end

      form = form_class.new
      form.build_photo(url: 'https://example.com')
      form.photo.mark_for_destruction

      expect(form.attributes['photo_attributes']['_destroy']).to be true
    end
  end

  describe 'allow_destroy for has_many' do
    it 'marks existing record for destruction when allow_destroy is true' do
      nested_class = Class.new(Voids::Base) do
        attribute :id, :integer
        attribute :url, :string
      end
      stub_const('ImageForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_many :images, allow_destroy: true
      end

      form = form_class.new
      form.images.new(id: 1, url: 'https://example.com/1.jpg')
      form.images.new(id: 2, url: 'https://example.com/2.jpg')

      form.images_attributes = [
        { id: 1, _destroy: true },
        { id: 2, url: 'updated.jpg' }
      ]

      expect(form.images[0].marked_for_destruction?).to be true
      expect(form.images[1].marked_for_destruction?).to be false
    end

    it 'does not mark for destruction when allow_destroy is false' do
      nested_class = Class.new(Voids::Base) do
        attribute :id, :integer
        attribute :url, :string
      end
      stub_const('ImageForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_many :images
      end

      form = form_class.new
      form.images.new(id: 1, url: 'https://example.com/1.jpg')
      form.images_attributes = [{ id: 1, _destroy: true }]

      expect(form.images[0].marked_for_destruction?).to be false
    end

    it 'ignores _destroy for new records without id' do
      nested_class = Class.new(Voids::Base) do
        attribute :url, :string
      end
      stub_const('ImageForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_many :images, allow_destroy: true
      end

      form = form_class.new
      form.images_attributes = [
        { url: 'https://example.com/1.jpg', _destroy: true }
      ]

      expect(form.images.count).to eq(0)
    end

    it 'includes _destroy in attributes for marked records' do
      nested_class = Class.new(Voids::Base) do
        attribute :id, :integer
        attribute :url, :string
      end
      stub_const('ImageForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_many :images, allow_destroy: true
      end

      form = form_class.new
      form.images.new(id: 1, url: 'https://example.com/1.jpg')
      form.images[0].mark_for_destruction

      attrs = form.attributes['images_attributes']
      expect(attrs[0]['_destroy']).to be true
    end

    it 'handles mixed destroy and update operations' do
      nested_class = Class.new(Voids::Base) do
        attribute :id, :integer
        attribute :url, :string
      end
      stub_const('ImageForm', nested_class)

      form_class = Class.new(Voids::Base) do
        has_many :images, allow_destroy: true
      end

      form = form_class.new
      form.images.new(id: 1, url: 'keep.jpg')
      form.images.new(id: 2, url: 'delete.jpg')
      form.images.new(id: 3, url: 'update.jpg')

      form.images_attributes = [
        { id: 1, url: 'keep.jpg' },
        { id: 2, _destroy: '1' },
        { id: 3, url: 'updated.jpg' },
        { url: 'new.jpg' }
      ]

      expect(form.images.count).to eq(4)
      expect(form.images[0].marked_for_destruction?).to be false
      expect(form.images[1].marked_for_destruction?).to be true
      expect(form.images[2].url).to eq('updated.jpg')
      expect(form.images[3].url).to eq('new.jpg')
    end
  end

  describe 'reject_if: :all_blank, as in ActiveRecord' do
    before do
      stub_const('ImageForm', Class.new(Voids::Base) do
        attribute :url, :string
        attribute :caption, :string
      end)
      stub_const('PhotoForm', Class.new(Voids::Base) { attribute :url, :string })
    end

    it 'rejects has_many rows whose values, other than _destroy, are all blank' do
      form = Class.new(Voids::Base) { has_many :images, reject_if: :all_blank }.new(
        images_attributes: [{ url: '', caption: nil, _destroy: '0' }, { url: 'a.jpg', caption: '' }]
      )

      expect(form.images.map(&:url)).to eq(['a.jpg'])
    end

    it 'calls a zero-argument reject_if method without the attributes, as ActiveRecord does' do
      form_class = Class.new(Voids::Base) do
        attr_accessor :skip

        has_one :photo, reject_if: :skip_photo?
        has_many :images, reject_if: :skip_photo?

        private

        def skip_photo?
          skip
        end
      end

      skipping = form_class.new.tap { |form| form.skip = true }
      skipping.assign_attributes(photo_attributes: { url: 'a.jpg' }, images_attributes: [{ url: 'b.jpg' }])
      keeping = form_class.new(photo_attributes: { url: 'a.jpg' })

      expect([skipping.photo, skipping.images.size]).to eq([nil, 0])
      expect(keeping.photo.url).to eq('a.jpg')
    end

    it 'rejects an all-blank has_one' do
      form = Class.new(Voids::Base) { has_one :photo, reject_if: :all_blank }.new(photo_attributes: { url: '' })

      expect(form.photo).to be_nil
    end
  end

  describe 'blank attributes for has_one' do
    let(:form_class) do
      Class.new(Voids::Base) do
        has_one :photo
      end
    end

    before do
      stub_const('PhotoForm', Class.new(Voids::Base) { attribute :url, :string })
    end

    it 'builds an empty form for an empty hash, as ActiveRecord does' do
      form = form_class.new(photo_attributes: {})

      expect(form.photo).to be_a(PhotoForm)
      expect(form.photo.url).to be_nil
    end

    it 'leaves the association alone for nil' do
      form = form_class.new

      form.photo_attributes = nil

      expect(form.photo).to be_nil
    end
  end

  describe 'on_assign: :replace for has_many' do
    let(:form_class) do
      Class.new(Voids::Base) do
        has_many :images, on_assign: :replace
      end
    end

    before do
      stub_const('ImageForm', Class.new(Voids::Base) do
        attribute :id, :integer
        attribute :url, :string
      end)
    end

    it 'replaces the existing rows rather than appending to them' do
      form = form_class.new(images_attributes: [{ url: 'old.jpg' }])

      form.images_attributes = [{ url: 'new.jpg' }]

      expect(form.images.map(&:url)).to eq(['new.jpg'])
    end

    it 'replaces rows with matching ids rather than updating them' do
      form = form_class.new(images_attributes: [{ id: 1, url: 'old.jpg' }, { id: 2, url: 'other.jpg' }])

      form.images_attributes = [{ id: 1, url: 'new.jpg' }]

      expect(form.images.map { |image| [image.id, image.url] }).to eq([[1, 'new.jpg']])
    end

    it 'empties the collection when given no rows' do
      form = form_class.new(images_attributes: [{ url: 'old.jpg' }])

      form.images_attributes = []

      expect(form.images).to be_empty
    end

    it 'keeps merging by default' do
      merging_class = Class.new(Voids::Base) { has_many :images }
      form = merging_class.new(images_attributes: [{ url: 'old.jpg' }])

      form.images_attributes = [{ url: 'new.jpg' }]

      expect(form.images.map(&:url)).to eq(%w[old.jpg new.jpg])
    end

    it 'rejects unknown on_assign values' do
      expect { Class.new(Voids::Base) { has_many :images, on_assign: :append } }
        .to raise_error(ArgumentError, /on_assign/)
    end

    it 'is not available for has_one' do
      expect { Class.new(Voids::Base) { has_one :image, on_assign: :replace } }
        .to raise_error(ArgumentError, /on_assign/)
    end
  end
end
