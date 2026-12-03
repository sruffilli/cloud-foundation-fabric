# Copyright 2026 Google LLC
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

from pathlib import Path
import pytest
import tftest

_REPO_ROOT = Path(__file__).parents[3]


def test_network_attachments_merged_outputs(plan_summary, tmp_path):
  "Verify network_attachment_ids merges default and ignore_accept_lists."
  module_dir = (_REPO_ROOT / 'modules/net-vpc').resolve()
  (tmp_path / 'main.tf').write_text(f'''
module "vpc" {{
  source     = "{module_dir}"
  project_id = "test-project"
  name       = "test"
  subnets = [{{
    name          = "prod"
    region        = "europe-west1"
    ip_cidr_range = "10.0.0.0/24"
  }}]
  network_attachments = {{
    default-na = {{
      subnet = "europe-west1/prod"
    }}
    managed-na = {{
      subnet                       = "europe-west1/prod"
      ignore_producer_accept_lists = true
    }}
  }}
}}

output "network_attachment_id_keys" {{
  value = sort(keys(module.vpc.network_attachment_ids))
}}
''')
  summary = plan_summary(tmp_path)
  assert ('module.vpc.google_compute_network_attachment.default["default-na"]'
          in summary.values)
  assert ('module.vpc.google_compute_network_attachment.'
          'default_ignore_accept_lists["managed-na"]' in summary.values)
  assert summary.outputs['network_attachment_id_keys']['value'] == [
      'default-na',
      'managed-na',
  ]


def test_network_attachments_ignore_accept_lists_validation(plan_summary):
  "Reject ignore_producer_accept_lists when automatic_connection is true."
  with pytest.raises(
      tftest.TerraformTestError,
      match=(r'Cannot set ignore_producer_accept_lists when '
             r'automatic_connection is true\.'),
  ):
    plan_summary(
        'modules/net-vpc',
        tf_var_files=['common.tfvars'],
        subnets=(
            '[{name="prod", region="europe-west1", ip_cidr_range="10.0.0.0/24"}]'
        ),
        network_attachments=('{'
                             'invalid-na = {'
                             'subnet = "europe-west1/prod", '
                             'automatic_connection = true, '
                             'ignore_producer_accept_lists = true'
                             '}'
                             '}'),
    )
