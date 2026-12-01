# frozen_string_literal: true

module RecordingStudioApi
  module AccessRequests
    # Key creation stays on the current root. Access points are the ones in that tree.
    module AccessPointRootChoice
      extend ActiveSupport::Concern

      private

      def access_point_candidates_for_request
        available_access_point_recordings(keys_current_root)
      end
    end
  end
end
