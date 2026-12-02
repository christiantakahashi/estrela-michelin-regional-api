# CORS (Cross-Origin Resource Sharing).
#
# O front roda em http://localhost:5173 (Vite) e a API em http://localhost:3000.
# Para o navegador, são "origens" diferentes, e ele bloqueia a resposta da API
# a menos que a API diga que aquela origem pode ler. É isso que este arquivo faz.
#
# Para liberar outra origem (ex.: o front publicado), defina CORS_ORIGINS com as
# origens separadas por vírgula. Reinicie o servidor depois de mudar este arquivo.
Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    origins(*ENV.fetch("CORS_ORIGINS", "http://localhost:5173,http://127.0.0.1:5173").split(","))

    # A API só tem leituras (GET). O X-Client-Id é o cabeçalho do histórico (RN-C09).
    resource "/api/*",
      headers: :any,
      methods: [ :get, :options, :head ]
  end
end
