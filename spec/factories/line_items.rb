# frozen_string_literal: true

FactoryBot.define do
  factory :line_item, class: "CheckoutTax::LineItem" do
    description { "music CD" }
    quantity { 1 }
    unit_price { CheckoutTax::Money.parse("14.99") }
    tax_class { :general }
    imported { false }

    trait :imported do
      imported { true }
    end

    skip_create
    initialize_with { new(**attributes) }
  end
end
