Write clipboard metadata when copying text from dom0

With the image clipboard on `main`, Global Config's "Copy system information to global clipboard" button and the updater's copy button can leave an old image ready to paste. If a qube copied an image before, the next paste into another qube delivers that image instead of the copied text. The copy helper behind both buttons replaces the text but keeps the previous copy's metadata, and qubes-guid reads that metadata to decide whether a paste sends text or an image. Released 4.3 copies only text, so only `main` is affected.

The helper now writes the metadata of a dom0 text copy, the same way qui-clipboard already does for its own dom0 copy. I moved the metadata writer from qui-clipboard into `gtk_utils`, so both now use the same writer. Deleting the metadata would also fix the paste, but qubes-guid uses its timestamp to discard replies to older copy requests.

One side effect: qui-clipboard now reads this record instead of guessing from file sizes. As a result, a dom0 copy of 65,000 bytes or more no longer shows "size exceeded". This touches the same qui-clipboard code as #361, and the two branches merge without conflict.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 with qubes-gui-daemon and qubes-gui-agent built from `main`, in dom0 and two throwaway qubes. A dom0 package built from `main` doesn't install on 4.3, so I backported the `gtk_utils` part onto `v4.3.26` and tested that build. I copied an image in one qube and pressed Global Config's copy button. With the official 4.3.26-1 package the other qube then received the image, and with the change it received the text. A text copy between the qubes, a second dom0 copy and qui-clipboard's notification all still worked. I didn't test the updater's button, qui-clipboard's own copy and clear with the moved writer, or a copy of 65,000 bytes or more, but those two qui-clipboard actions write byte-identical records before and after the change in the CI image. Screenshots and logs: PROOF_URL

</details>
