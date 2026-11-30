module Api
  module V1
    # GET /api/v1/restaurants/search
    # Recebe os critérios, chama o RestaurantSearch e devolve o JSON do contrato.
    class RestaurantsController < ApplicationController
      def search
        search = RestaurantSearch.new(search_params)

        # Parâmetro inválido (cidade que não existe, preço 7...): 422 Unprocessable Content.
        # O front (client.ts) lê o "fields" para mostrar o erro.
        unless search.valid?
          return render json: { error: "invalid_params", fields: search.invalid_fields },
                        status: :unprocessable_content
        end

        # RN-C09: guarda a busca no histórico do cliente identificado pelo
        # cabeçalho X-Client-Id. Sem o cabeçalho, a busca funciona e nada é gravado.
        SearchHistory.record(client_id: request.headers["X-Client-Id"], criteria: search.criteria)

        render json: {
          ordering: search.ordering,
          results: search.results.map { |item| result_json(item) },
          suggestion: search.suggestion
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
      def result_json(item)
        restaurant = item.restaurant

        {
          id: restaurant.id,
          name: restaurant.name,
          city: restaurant.city.name,
          neighborhood: restaurant.neighborhood,
          price_range: restaurant.price_range,
          average_rating: restaurant.average_rating.to_f,
          compatibility: item.compatibility,
          matched_tags: item.matched_tags,
          is_new: restaurant.recently_approved?
        }
      end
    end
  end
end
