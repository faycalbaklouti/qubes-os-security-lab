RFC kit: tools/xenstored use-after-free after XS_RELEASE with a stubdomain

Base: xen.git staging fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4
Commits (branch h1/xenstored-split in ../xen-post):
  aa1fa2b4cb tools/xenstored: drop device model references in do_release()
  1a31767e1d tools/xenstored: clear conn->in in domain_conn_reset()

To:  xen-devel@lists.xenproject.org
Cc:  Juergen Gross, Julien Grall, Anthony PERARD (get_maintainer.pl for
     tools/xenstored/domain.c), security@xenproject.org
From: faycalbaklouti <uugzozefng@proton.me>
No Signed-off-by (pseudonymous author, cannot certify DCO).

Checked: applies with git am --3way to the base, builds (debug=y/n,
-Werror), harness modes 1-4 pass with both patches (see ../harness/logs).
Not sent. ON HOLD: needs the end-to-end soft-reset run described in ../../SUMMARY.md before mailing.
