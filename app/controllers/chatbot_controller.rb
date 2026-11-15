class ChatbotController < ApplicationController
  allow_unauthenticated_access

  def show
    node_id = params[:node_id].presence || session[:chatbot_node].presence || "inicio"
    session[:chatbot_node] = node_id
    @node = ChatbotNode.find(node_id)

    respond_to do |format|
      format.html
      format.json { render json: @node }
    end
  end

  def restart
    session[:chatbot_node] = "inicio"
    redirect_to chatbot_path(node_id: "inicio")
  end
end
