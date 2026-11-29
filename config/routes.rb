Rails.application.routes.draw do
  # Tudo que o front chama fica em /api/v1/... O "v1" permite mudar o formato
  # no futuro (v2) sem quebrar quem ainda usa a versão antiga.
  namespace :api do
    namespace :v1 do
      # Opções para o front montar os filtros da busca (UC-C04, passo 1).
      get "search_options", to: "search_options#show"

      # UC-C04 Buscar restaurantes por contexto.
      get "restaurants/search", to: "restaurants#search"
    end
  end

  # Responde 200 se a aplicação subiu sem erro.
  get "up" => "rails/health#show", as: :rails_health_check
end
