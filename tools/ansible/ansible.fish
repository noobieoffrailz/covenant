# Hides one harmless warning: Ansible's own code still imports DSA, which its cryptography
# library is about to drop. Remove when Ansible has fixed it (checked in 2.22.1)
set -gx PYTHONWARNINGS "ignore:DSA is deprecated"
