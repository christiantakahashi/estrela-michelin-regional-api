module Api
  module V1
    # GET /api/v1/restaurants/search
    # Recebe os critérios, chama o RestaurantSearch e devolve o JSON do contrato.
    class RestaurantsController < ApplicationController
      def search
        search = RestaurantSearch.new(search_params)

        render json: {
          ordering: "rating",
          results: search.restaurants.map { |restaurant| result_json(restaurant) },
          suggestion: nil
        }
      end

      private

      # Só deixa passar os parâmetros conhecidos (strong parameters).
      # Todos são opcionais (RN-C01).
      def search_params
        params.permit(:city_id, :min_rating, :price_range,
                      cuisines: [], occasions: [], vibes: [], amenities: [])
      end

      # Um cartão de resultado, no formato que o front (RestaurantCard) lê.
      def result_json(restaurant)
        {
          id: restaurant.id,
          name: restaurant.name,
          city: restaurant.city.name,
          neighborhood: restaurant.neighborhood,
          price_range: restaurant.price_range,
          average_rating: restaurant.average_rating.to_f,
          compatibility: nil,
          matched_tags: [],
          is_new: restaurant.recently_approved?
        }
      end
    end
  end
end
