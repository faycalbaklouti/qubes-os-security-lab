Title: Installer - disk volume management -  error on warning message

[How to file a helpful issue](https://www.qubes-os.org/doc/issue-tracking/)

### Qubes OS release
4.3.2





### Brief summary
When deleting partitions from a disk, the prompt message shows "%s"
instead of the partition identifier.





### Steps to reproduce
1. Attempt to install to disk with existing partitions.
2. Select a partition
3. Select the "remove" option



### Expected behavior
If a prompt appears it will show the partition identifier.




### Actual behavior
A prompt appears, but the text string contains "%s" 





### Additional information
Readily apparent when installing over an existing Qubes install.






