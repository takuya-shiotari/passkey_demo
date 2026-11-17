# ブラウザの PublicKeyCredential#toJSON() で送られてくる値を受け取り、
# WebAuthn 検証の失敗を JSON エラーとして返す共通処理
module WebauthnCredentialHandling
  extend ActiveSupport::Concern

  class VerificationFailed < StandardError; end

  RESPONSE_KEYS = %i[
    clientDataJSON attestationObject authenticatorData signature userHandle
    publicKey publicKeyAlgorithm
  ].freeze

  included do
    rescue_from WebAuthn::Error, VerificationFailed, with: :render_verification_failed
  end

  private
    def credential_params
      params.expect(credential: [
        :id, :rawId, :type, :authenticatorAttachment,
        { response: [ *RESPONSE_KEYS, { transports: [] } ], clientExtensionResults: {} }
      ]).to_h
    end

    # challenge は一度しか使えないよう、取り出すと同時に session から消す
    def consume_challenge!(key)
      session.delete(key).presence || raise(VerificationFailed, "challenge not found")
    end

    def render_verification_failed(error)
      Rails.logger.warn("[WebAuthn] verification failed: #{error.class}: #{error.message}")
      render json: { error: "パスキーを確認できませんでした。もう一度お試しください。" }, status: :unprocessable_content
    end
end
