# frozen_string_literal: true

# Payload hashes as produced by JSON.parse: string keys, money as strings.
FactoryBot.define do
  factory :item_payload, class: Hash do
    description { "music CD" }
    quantity { 1 }
    unit_price { "14.99" }
    tax_class { "general" }
    imported { false }

    skip_create
    initialize_with { attributes.transform_keys(&:to_s) }
  end

  factory :payload, class: Hash do
    transient do
      items { [build(:item_payload)] }
    end

    skip_create
    initialize_with { { "items" => items } }
  end
end
