class ApplicationController < ActionController::API
  include Authenticatable

  rescue_from AuthenticationError, with: :unauthorized
  rescue_from AuthorizationError,  with: :forbidden
  rescue_from ActiveRecord::RecordNotFound, with: :not_found
  rescue_from ActiveRecord::RecordInvalid,  with: :unprocessable

  private

  def pagination_meta(scope)
    {
      current_page:  scope.current_page,
      next_page:     scope.next_page,
      prev_page:     scope.prev_page,
      total_pages:   scope.total_pages,
      total_count:   scope.total_count,
      per_page:      scope.limit_value
    }
  end

  def unauthorized(e)
    render json: { error: e.message }, status: :unauthorized
  end

  def forbidden(e)
    render json: { error: e.message }, status: :forbidden
  end

  def not_found(e)
    render json: { error: e.message }, status: :not_found
  end

  def unprocessable(e)
    render json: { errors: e.record.errors.full_messages }, status: :unprocessable_entity
  end

  
end
