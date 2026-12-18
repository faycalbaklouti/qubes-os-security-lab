fn main() {
    println!("cargo:rerun-if-changed=src/gntalloc_helper.c");
    let out = std::env::var("OUT_DIR").unwrap();
    let status = std::process::Command::new("cc")
        .args(["-O2", "-Wall", "-Wextra", "-Werror", "-fPIC", "-c", "src/gntalloc_helper.c", "-o"])
        .arg(format!("{out}/gntalloc_helper.o"))
        .status()
        .expect("cc");
    assert!(status.success());
    let status = std::process::Command::new("ar")
        .args(["crs", &format!("{out}/libgntalloc_helper.a"), &format!("{out}/gntalloc_helper.o")])
        .status()
        .expect("ar");
    assert!(status.success());
    println!("cargo:rustc-link-search=native={out}");
    println!("cargo:rustc-link-lib=static=gntalloc_helper");
}
