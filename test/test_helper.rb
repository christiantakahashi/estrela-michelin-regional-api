ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Cria um restaurante aprovado e elegível para a busca, com as tags pelo nome
    # da fixture (ex.: tags: %i[italiana romantico aconchegante]).
    # Usado nos testes da busca para montar cada cenário de forma explícita.
    def create_restaurant(name:, city: :maringa, price_range: 2, average_rating: 4.0,
                          approved_days_ago: 100, tags: %i[romantico aconchegante])
      Restaurant.create!(
        name: name,
        city: cities(city),
        price_range: price_range,
        average_rating: average_rating,
        status: :approved,
        approved_at: approved_days_ago.days.ago,
        tags: tags.map { |tag| tags(tag) }
      )
    end
  end
end
