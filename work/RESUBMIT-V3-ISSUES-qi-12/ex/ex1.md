Title: Color codes display in console update

### Qubes OS release

4.3.2



### Brief summary

Color codes display as text in the TUI of console updates.



### Steps to reproduce

Run `qubes-dom0-update`.



### Expected behavior

Color codes should not show.



### Actual behavior

```
======================================================================================
 Package                   Arch    Version                   Repository           Size
======================================================================================
Installing:
 _[1m_[32mkernel                   _(B_[m x86_64  1000:6.18.57-1.qubes.fc41 qubes-dom0-current   14 M
 _[1m_[32mkernel-devel             _(B_[m x86_64  1000:6.18.57-1.qubes.fc41 qubes-dom0-current   16 M
 _[1m_[32mkernel-modules           _(B_[m x86_64  1000:6.18.57-1.qubes.fc41 qubes-dom0-current   87 M
```



### Additional information






