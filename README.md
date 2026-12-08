[![Gem version](https://badge.fury.io/rb/voids.svg)](https://badge.fury.io/rb/voids)
[![CircleCI](https://dl.circleci.com/status-badge/img/gh/sul-dlss/voids/tree/main.svg?style=svg)](https://dl.circleci.com/status-badge/redirect/gh/sul-dlss/voids/tree/main)
[![Codecov](https://codecov.io/github/sul-dlss/voids/graph/badge.svg?token=5PZ9TARO34)](https://codecov.io/github/sul-dlss/voids)

# Voids

_fill it in_.

Voids is a form object pattern that works with Rails form helpers and validations without requiring database persistence.

Most forms don't map to a single database table; some don't map to the database at all. This gem provides form objects that implement the ActiveModel interface—associations, validations, nested attributes, dirty tracking—without requiring ActiveRecord.

Built on ActiveModel, so the Rails conventions you already know work here. Use the same validations, callbacks, attribute types, and form helpers. Forms integrate with `form_with` and `fields_for` without configuration. Error handling, i18n, dirty tracking, and model naming all follow standard Rails patterns.

## Installation

You've done this before:

```ruby
gem 'voids'
```


## Usage

### Basic form with attributes

```ruby
class PostForm < Voids::Base
  attribute :title, :string
  attribute :content, :string
  attribute :created_at, :datetime, default: -> { Time.current }

  validates :title, presence: true
  validates :content, presence: true
  validates :created_at, presence: true
end

form = PostForm.new(title: "hello", content: "world")
form.valid? # true
```

`Voids::Base` includes a default `empty?` implementation: a form is empty when all `attributes` values are blank.
Override this in subclasses if your form uses custom emptiness semantics.

### Inheriting attributes from models

Pull attribute definitions from existing models instead of manually defining each one.

```bash
rails g model Post title:string content:text
```

```ruby
class Post < ApplicationRecord; end

class PostForm < Voids::Base
  inherit_attributes_from Post, except: [:created_at, :updated_at]
end
```

Use `only:` to include specific attributes:

```ruby
class PostForm < Voids::Base
  inherit_attributes_from Post, only: [:title, :content]
end
```

Inherited attributes work with `from_model` and preserve the model's attribute types.

### Inheriting validations from models

Copy validation rules from existing models.

```ruby
class Post < ApplicationRecord
  validates :title, presence: true, length: { minimum: 3 }
  validates :content, presence: true
end

class PostForm < Voids::Base
  inherit_attributes_from Post, only: [:title, :content]
  inherit_validations_from Post, only: [:title]

  validates :content, presence: true, length: { minimum: 50 }
end
```

Use `only:` and `except:` to control which validations are inherited.

#### What doesn't copy

Some validators are skipped because they don't translate cleanly to form objects:

**Proc/lambda conditionals** - Validators with `if: -> { ... }` or `unless: -> { ... }` are skipped. The closure captures the source class context and won't work correctly on the form.

```ruby
validates :content, presence: true, if: -> { published? }
```

**Symbol conditionals** work fine, but the form must define the method:

```ruby
validates :content, presence: true, if: :published?

def published?
  status == "published"
end
```

**Association validators** - `validates_associated` references ActiveRecord associations that don't exist on forms. These are always skipped.

**Custom validators** work if they're `EachValidator` subclasses. Validators that call methods specific to the source model will fail at runtime.

**Missing attributes** - If you inherit a validation for an attribute that doesn't exist on the form, it will raise at runtime. Use `inherit_attributes_from` first or define the attribute manually.

### Associations

```ruby
class ImageForm < Voids::Base
  attribute :url, :string
  validates :url, presence: true
end

class PostForm < Voids::Base
  has_one :cover_photo  # defaults to CoverPhotoForm
  has_many :images      # defaults to ImageForm

  attribute :title, :string
  validates :title, presence: true
end

form = PostForm.new
form.images.new(url: "https://example.com/image.jpg")
form.images.count # 1
```

`has_many` associations return a collection proxy that supports common collection methods:

```ruby
form.images.any? # true/false
form.images.any? { |image| image.url.present? } # true/false
form.images.reverse # array in reverse order
form.images.last # the last image
form.images - blank_images # array, as with ActiveRecord collections (also +, &, |)
form.images.delete(image) # removes it from the collection
```

Notes:

1. `any?` supports both no-block and block forms.
2. `reverse` returns a reversed array view and does not mutate the underlying proxy order.
3. `to_a` is still available when explicit array conversion is desired.
4. `dup` returns a copy with its own records, so changing the copy leaves the form's collection alone.

Declare several associations that share options in one call:

```ruby
class PostForm < Voids::Base
  has_many :images, :tags, allow_destroy: true
  has_one :cover_photo, :author
end
```

`class_name:` names a single class, so it can only be given with a single association.

### Prepopulating blank nested forms

Opt associations in with `prepopulate:`, then call `prepopulate!` before rendering, so the
form shows blank rows to fill in:

```ruby
class PostForm < Voids::Base
  has_many :images, prepopulate: 2     # at least two rows
  has_many :tags, prepopulate: true    # at least one row
  has_one :cover_photo, prepopulate: true
  has_many :comments                   # left alone
end

form = PostForm.new.prepopulate!
form.images.count # 2
form.tags.count # 1
form.cover_photo # a blank CoverPhotoForm
```

`prepopulate!` keeps rows already present (topping up `has_many` rows to the count) and
recurses into every nested form, so nested forms with their own `prepopulate:` options are
prepopulated too. It returns the form.

### Nested attributes from params

```ruby
params = {
  title: "hello",
  cover_photo_attributes: { url: "https://example.com/cover.jpg" },
  images_attributes: [
    { url: "https://example.com/1.jpg" },
    { url: "https://example.com/2.jpg" }
  ]
}

form = PostForm.new(params)
form.cover_photo.url # "https://example.com/cover.jpg"
form.images.count # 2
```

### Load from model

Class method creates a new instance:

```ruby
post = Post.find(1)
form = PostForm.from_model(post)

form.title # value from post
form.cover_photo.url # value from post.cover_photo
form.images.count # post.images.count
```

Instance method for existing forms:

```ruby
form = PostForm.new
form.from_model(post)
```

### Validation with nested forms

Validations automatically cascade to nested forms and use the same validation context:

```ruby
form = PostForm.new(title: "hello")
form.images.new(url: nil) # invalid image

form.valid? # false
form.valid?(:publish) # false
form.errors.full_messages # includes nested form errors
```

Nested errors are copied onto the parent, keyed by the association and the nested
attribute. As in `ActiveRecord`, no error is added to the association itself:

```ruby
form.errors.messages.keys # => [:"images[0].url"]  (has_many)
form.errors.messages.keys # => [:"author.name"]    (has_one)
form.errors[:images]      # => []
```

### Extracting attributes for persistence

Use `model_attributes` for the form's own attributes:

```ruby
form = PostForm.new(title: "test")
form.model_attributes # => { "title" => "test", "content" => nil }

Post.create!(form.model_attributes)
```

Use `attributes` for all attributes including nested:

```ruby
form = PostForm.new(
  title: "test",
  images_attributes: [{ url: "image.jpg" }]
)

form.attributes
# => {
#   "title" => "test",
#   "content" => nil,
#   "images_attributes" => [{ "url" => "image.jpg" }]
# }

Post.create!(form.attributes) # works with accepts_nested_attributes_for
```

`serializable_hash` (and `as_json`) return the same hash, with optional `only:` and
`except:`, in the shape `new` accepts (e.g., for an ActiveJob serializer):

```ruby
PostForm.new(form.serializable_hash) # rebuilt through the *_attributes= writers
form.serializable_hash(only: [:title]) # => { "title" => "test" }
```

Rebuilding a form this way replays the nested writers, so `reject_if` and `_destroy`
apply just as they do to submitted params: rows they would drop are dropped again.

### ID tracking in nested forms

When editing existing records, nested forms update by id:

```ruby
post = Post.find(1) # has images with id: 1, 2, 3
form = PostForm.from_model(post)

form.images_attributes = [
  { id: 1, url: "updated.jpg" },  # updates existing
  { url: "new.jpg" }               # creates new
]

form.images.count # 4 (3 original + 1 new)
form.images[0].url # "updated.jpg"
```

To have `*_attributes=` replace the collection instead (useful when rows are removed in
the browser rather than marked with `_destroy`), pass `on_assign: :replace`:

```ruby
class PostForm < Voids::Base
  has_many :images, on_assign: :replace
end

form.images_attributes = [{ url: "only.jpg" }]
form.images.count # 1

form.images_attributes = []
form.images.count # 0
```

`on_assign:` is `:merge` by default and is only available for `has_many`.

As in ActiveRecord, `reject_if: :all_blank` ignores rows whose values (other than `_destroy`)
are all blank, for `has_many` and `has_one`:

```ruby
has_many :images, reject_if: :all_blank
```

To keep blank rows on the form (e.g., ones `prepopulate!` added, so they redisplay) but drop
them before validating, use `prunes_blank`. It removes rows whose `empty?` is true, in a
`before_validation` callback that runs in declaration order with any others:

```ruby
has_many :keywords
prunes_blank :keywords                              # always
prunes_blank :keywords, keep_all_if_all_blank: true # unless all are blank, so presence validations report them
prunes_blank :contact_emails, keep_all_if_all_blank: -> { works_contact_email.blank? } # evaluated on the form
```

Override `empty?` on a nested form to change what counts as blank.

Use `primary_key` option for non-id identifiers:

```ruby
class ImageForm < Voids::Base
  attribute :uuid, :string
  attribute :url, :string
end

class PostForm < Voids::Base
  has_many :images, primary_key: :uuid
end

form = PostForm.new
form.images.new(uuid: "abc-123", url: "original.jpg")

form.images_attributes = [
  { uuid: "abc-123", url: "updated.jpg" }  # updates by uuid
]

form.images.first.url # "updated.jpg"
```

Works with `has_one` and `has_many`. Defaults to `:id`.

### Destroying nested forms

Mark nested records for deletion with `allow_destroy: true`:

```ruby
class PostForm < Voids::Base
  has_many :images, allow_destroy: true
end

post = Post.find(1) # has images with id: 1, 2, 3
form = PostForm.from_model(post)

form.images_attributes = [
  { id: 1, url: "updated.jpg" },  # updates existing
  { id: 2, _destroy: true },      # marks for deletion
  { url: "new.jpg" }               # creates new
]

form.images[1].marked_for_destruction? # true
form.attributes["images_attributes"][1]["_destroy"] # true
```

When extracting attributes, records marked for destruction include `_destroy: true`. Works with has_one and has_many.

### Dirty tracking

Track attribute changes:

```ruby
form = PostForm.new(title: "original")
form.title = "changed"

form.title_changed? # true
form.title_was # "original"
form.changes # { "title" => ["original", "changed"] }
```

`assign_attributes` resets dirty tracking when it finishes, so the form reports
itself as clean and the assignments move to `previous_changes`. Pass
`changes_applied: false` to keep dirty tracking intact, which is useful when the
caller needs to know what a params hash actually changed:

```ruby
form = PostForm.new(title: "original")
form.assign_attributes(params[:post], changes_applied: false)

form.changed? # true
form.changes  # { "title" => ["original", "submitted"] }
```

Attributes can be passed positionally or as keywords; `:changes_applied` is
never treated as an attribute. Nested forms assigned through `*_attributes=`
writers still reset their own dirty tracking, since those writers follow the
Rails setter convention and take no options.

Resetting dirty tracking doesn't evaluate defaults nobody has read: a default
such as `default: -> { SecureRandom.uuid }` runs once, when the attribute is
first read, not every time a form is built.

### Normalization

Normalize attribute values on assignment. Works on Rails 6+, not just 7.1+.

Normalization is idempotent—applying it multiple times produces the same result as applying it once.

```ruby
class UserForm < Voids::Base
  attribute :email, :string
  attribute :phone, :string

  normalizes :email, with: ->(email) { email.strip.downcase }
  normalizes :phone, with: ->(phone) { phone.delete("^0-9").delete_prefix("1") }
end

form = UserForm.new(email: " TEST@EXAMPLE.COM\n")
form.email # "test@example.com"

form = UserForm.new(phone: "1-555-123-4567")
form.phone # "5551234567"
```

Normalize multiple attributes with one call:

```ruby
class PostForm < Voids::Base
  attribute :title, :string
  attribute :author, :string

  normalizes :title, :author, with: ->(value) { value.strip }
end
```

By default, normalization skips nil values. Override with `apply_to_nil: true`:

```ruby
normalizes :email, with: ->(email) { email || "default@example.com" }, apply_to_nil: true
```

Shorthands cover common cases:

```ruby
normalizes_whitespace :title, :email   # strip; blank becomes nil
normalizes_path :mount_path            # strip; backslashes become slashes; blank becomes nil
normalizes_array_compact_blank :tags   # remove blank entries (e.g., a multiple select's blank option)
```

### Callbacks

Hook into the validation lifecycle:

```ruby
class PostForm < Voids::Base
  attribute :title, :string

  before_validation :normalize_title
  after_validation :log_errors

  def normalize_title
    self.title = title&.strip&.downcase
  end

  def log_errors
    Rails.logger.error(errors.full_messages) if errors.any?
  end
end
```

### Rails form integration

#### model naming

Form classes automatically strip the "Form" suffix for Rails form helpers:

```ruby
class PostForm < Voids::Base
  attribute :title, :string
end

form = PostForm.new
form.model_name.param_key # "post"
# rails generates: <input name="post[title]">
```

Override when needed:

```ruby
class AdminArticleForm < Voids::Base
  model_name_for :article
end

form.model_name.param_key # "article"
```

#### persistence detection

Forms automatically detect persistence via the `id` attribute:

```ruby
class PostForm < Voids::Base
  attribute :id, :integer
  attribute :title, :string
end

form = PostForm.new
form.persisted? # false

form = PostForm.new(id: 123)
form.persisted? # true
form.to_param # "123"
```

Override for custom logic:

```ruby
class PostForm < Voids::Base
  def persisted?
    # custom logic
  end

  def to_param
    # custom logic
  end
end
```

#### i18n

Standard ActiveModel translation support:

```yaml
# config/locales/en.yml
en:
  activemodel:
    attributes:
      post:  # uses model_name, not PostForm
        title: "Post Title"
    errors:
      models:
        post:
          attributes:
            title:
              blank: "must be provided"
```

#### strong parameters

Include `Voids::PermittedParams` to derive strong parameters from a form's attributes and
nested forms (which are listed with their own permitted params when they include it too):

```ruby
class PostForm < Voids::Base
  include Voids::PermittedParams

  attribute :id, :integer
  attribute :title, :string
  attribute :tags, array: true, default: -> { [] }
  has_many :images

  def self.immutable_attributes
    [:id]
  end
end

PostForm.permitted_params # => [:title, { tags: [] }, { images_attributes: [:url] }]

# In a controller: {} if the form params are absent, or a 400 (ParameterMissing) with required: true
PostForm.new(PostForm.params_from(params, required: true))
```

`params_from` uses `permit` rather than `expect`, which drops the indexed nested hashes that
`fields_for` submits. Attributes declared with `array: true` (which Voids records, though
ActiveModel ignores it) are permitted as arrays, and nested forms whose association has
`allow_destroy: true` also permit `_destroy`.

#### passing forms to jobs

`Voids::FormSerializer` is an ActiveJob serializer, so jobs can take forms as arguments and get
the same form class back:

```ruby
# config/initializers/custom_serializers.rb
require 'voids/form_serializer'
Rails.application.config.active_job.custom_serializers << Voids::FormSerializer
```

Subclass it to serialize only some forms (override `klass`) or to change what is stored
(override the private `serializable_attributes(form)`).

## License

MIT.
