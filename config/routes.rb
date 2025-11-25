Rails.application.routes.draw do
  root "transcriptions#index"

  get '/transcribe', to: 'transcriptions#index'
  post '/transcriptions', to: 'transcriptions#create'
  get '/summary/:id', to: 'transcriptions#summary'
end
