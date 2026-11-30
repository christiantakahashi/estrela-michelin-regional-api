module Api
  module V1
    # GET /api/v1/search_options
    # Devolve as opções que o front usa para montar os filtros da busca.
    class SearchOptionsController < ApplicationController
      # Opções de nota mínima oferecidas no filtro ("4,0 ou mais").
      MIN_RATINGS = [ 3.0, 3.5, 4.0, 4.5 ].freeze

      def show
        tags = tags_by_category

        render json: {
          cities: City.order(:name).map { |city| { id: city.id, name: city.name, state: city.state } },
          # A tela de filtros do front (SearchFilters.tsx) lê uma lista por categoria,
          # direto na raiz do JSON: options.occasions, options.vibes...
          cuisines: tags["cuisine"],
          occasions: tags["occasion"],
          vibes: tags["vibe"],
          amenities: tags["amenity"],
          # Mesmo conteúdo agrupado, como no contrato original (types.ts do front).
          tags: tags,
          price_ranges: Restaurant::PRICE_RANGES.to_a,
          min_ratings: MIN_RATINGS
        }
      end

      private

      # { "cuisine" => [{id:, name:}, ...], "occasion" => [...], "vibe" => [...], "amenity" => [...] }
      # Toda categoria aparece, mesmo vazia, para o front não precisar testar se a chave existe.
      def tags_by_category
        grouped = Tag.order(:name).group_by(&:category)

        Tag.categories.keys.index_with do |category|
          Array(grouped[category]).map { |tag| { id: tag.id, name: tag.name } }
        end
      end
    end
  end
end
