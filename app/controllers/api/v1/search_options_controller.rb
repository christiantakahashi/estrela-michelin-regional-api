module Api
  module V1
    # GET /api/v1/search_options
    # Devolve as opções que o front usa para montar os filtros da busca.
    class SearchOptionsController < ApplicationController
      # Opções de nota mínima oferecidas no filtro ("4,0 ou mais").
      MIN_RATINGS = [ 3.0, 3.5, 4.0, 4.5 ].freeze

      def show
        render json: {
          cities: City.order(:name).map { |city| { id: city.id, name: city.name, state: city.state } },
          price_ranges: Restaurant::PRICE_RANGES.to_a,
          min_ratings: MIN_RATINGS
        }
      end
    end
  end
end
