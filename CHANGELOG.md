# [Unreleased]

- ...

# [4.0.0] - Unreleased

- **Breaking:** building a form no longer evaluates default procs nobody has read. `changes_applied` (run by `new` and `assign_attributes`) used to materialize every attribute, so a default such as `-> { SecureRandom.uuid }` ran on every `new`. Defaults are now evaluated once, when first read. Dirty tracking is otherwise unchanged.
- Add `prepopulate:` (`has_many`: `true` or a minimum row count; `has_one`: `true`; `false` for either turns it off) and `#prepopulate!`, which builds blank nested forms for rendering and recurses into nested forms.
- Add `on_assign: :replace` for `has_many`, so `*_attributes=` replaces the collection (blank input empties it) instead of merging by primary key.
- `has_many` and `has_one` accept several association names sharing the same options (`has_many :images, :tags`). `class_name:` is only allowed with a single name.
- Add `#serializable_hash` (with `only:`/`except:`) and `#as_json`, returning `attributes` in the shape `new` accepts. Rebuilding a form from it replays the `*_attributes=` writers, so `reject_if` and `_destroy` apply as they do to params.
- **Breaking:** assigning an empty hash to a `has_one` writer (`photo_attributes = {}`) now builds an empty nested form, as ActiveRecord does; only `nil` leaves the association alone. It used to be ignored.
- Fix `validate` skipping `before_validation`/`after_validation` callbacks and nested validation: ActiveModel aliases it to its own `valid?`, so it now aliases Voids' `valid?`.
- **Breaking:** assigning an unknown attribute (or `*_attributes` for an undeclared association) raises `ActiveModel::UnknownAttributeError`, as ActiveModel does, instead of `NoMethodError`.
- `has_many` collections support `-`, `+`, `&`, and `|` (returning arrays), `delete(*records)`, and `last`, as ActiveRecord collections do, and `dup` makes a copy with its own records (it used to share them).
- Support `reject_if: :all_blank`, as in ActiveRecord, and apply `reject_if` to `has_one` as well as `has_many`.
- Add opt-in `Voids::PermittedParams` (`permitted_params`, `immutable_attributes`, and `params_from(params, required:)`) for strong parameters in Rails apps, listing nested forms' params recursively.
- Add `prunes_blank`, which removes blank (`empty?`) `has_many` rows before validation, optionally keeping them all when every row is blank (`keep_all_if_all_blank:`, a boolean or a proc evaluated on the form).
- **Breaking (for `Voids::PermittedParams`):** only attributes declared with `array: true` are permitted as arrays; other untyped attributes are permitted as scalars. Voids now records `array: true`, which ActiveModel ignores. `permitted_params` also permits `_destroy` on nested forms whose association has `allow_destroy: true`.
- Add `normalizes_whitespace`, `normalizes_path`, and `normalizes_array_compact_blank`, shorthands for common `normalizes` cases (from Argo B3).
- Add opt-in `Voids::FormSerializer` (`require 'voids/form_serializer'`), an ActiveJob serializer that passes forms to jobs as their own class.
- Fix `normalizes` sharing one registry across every class, so a normalizer declared in one class no longer replaces another class's normalizer for the same attribute name.

# [3.0.0] - 2026-09-21

- **Breaking:** no longer add an `:invalid` error to the association itself when a nested form is invalid. Nested errors are copied to the parent under `association.attribute` / `association[index].attribute` keys only, matching `ActiveRecord`'s autosave association behavior, which `accepts_nested_attributes_for` implies. Callers that checked `errors[:association]` should check for the copied nested keys instead.
- Validate each nested form exactly once per parent validation, rather than two to three times.
- Make `AssociationProxy#any?` block-aware (matching Ruby collection semantics).

# [2.1.0] - 2026-09-15

- Propagate validation context to nested forms during parent validation.
- Validate nested forms even when parent validations fail, so nested errors still bubble up.
- Add `Voids::Base#empty?` with default emptiness semantics based on blank attributes.
- Add `AssociationProxy#reverse` for array-like read access without explicit `to_a` conversion.
- Add `changes_applied:` option to `Voids::Base#assign_attributes` so callers can bulk-assign attributes without resetting dirty tracking.
- Add CI/coverage/version badges to README

# [2.0.0] - 2026-09-14

- Re-released as voids gem

# [1.0.0] - 2026-01-13

- Initial release
