# Source lines behind the permalinks in body.md (QubesOS/qubes-issues#11374)

## qubes-core-admin at a9419362d5b9acfb72f855c8037f8d7323180505: qubes/api/admin.py lines 1425,1460

```
  1425	    def _get_template_feature_options(self):
  1426	        active = True
  1427	        if "+" in self.arg:
  1428	            untrusted_feature, untrusted_options = self.arg.split("+", 1)
  1429	            if untrusted_options == "deferred":
  1430	                active = False
  1431	        else:
  1432	            untrusted_feature = self.arg
  1433	        return untrusted_feature, active
  1434	
  1435	    @qubes.api.method(
  1436	        "admin.vm.feature.CheckWithTemplate",
  1437	        wants_arg=True,
  1438	        wants_payload=False,
  1439	        dest_adminvm=None,
  1440	        scope="local",
  1441	        read=True,
  1442	    )
  1443	    async def vm_feature_checkwithtemplate(self):
  1444	        # validation of self.arg done by qrexec-policy is enough
  1445	
  1446	        self.fire_event_for_permission()
  1447	        untrusted_feature, active = self._get_template_feature_options()
  1448	        try:
  1449	            value = self.dest.features.check_with_template(
  1450	                untrusted_feature, active=active
  1451	            )
  1452	        except KeyError:
  1453	            raise qubes.exc.QubesFeatureNotFoundError(
  1454	                self.dest, untrusted_feature
  1455	            )
  1456	        return value
  1457	
  1458	    @qubes.api.method(
  1459	        "admin.vm.feature.CheckWithNetvm",
  1460	        wants_arg=True,
```

## qubes-core-admin at a9419362d5b9acfb72f855c8037f8d7323180505: qubes/api/admin.py lines 1495,1515

```
  1495	        "admin.vm.feature.CheckWithTemplateAndAdminVM",
  1496	        wants_arg=True,
  1497	        wants_payload=False,
  1498	        dest_adminvm=None,
  1499	        scope="local",
  1500	        read=True,
  1501	    )
  1502	    async def vm_feature_checkwithtpladminvm(self):
  1503	        # validation of self.arg done by qrexec-policy is enough
  1504	
  1505	        self.fire_event_for_permission()
  1506	        untrusted_feature, active = self._get_template_feature_options()
  1507	        try:
  1508	            value = self.dest.features.check_with_template_and_adminvm(
  1509	                untrusted_feature, active=active
  1510	            )
  1511	        except KeyError:
  1512	            raise qubes.exc.QubesFeatureNotFoundError(
  1513	                self.dest, untrusted_feature
  1514	            )
  1515	        return value
```

## Branches containing c62902d2

```
c62902d2 Query features from active and deferred template (author Ben Grande, Thu Aug 6 17:42:49 2026 +0200)
  origin/HEAD -> origin/main
  origin/main
  origin/main-staging
  origin/master
release4.3 has _get_template_feature_options: no
4.4.1
4.3.55
```
