import ast
import os
import sys


def install_qubes_distinfo(admin_repo_dir: str, out_dir: str) -> str:
    os.makedirs(out_dir, exist_ok=True)
    dist_info = os.path.join(out_dir, "qubes-4.3.0.dist-info")
    os.makedirs(dist_info, exist_ok=True)

    setup_py = os.path.join(admin_repo_dir, "setup.py")
    with open(setup_py, "r", encoding="utf-8") as f:
        tree = ast.parse(f.read(), filename=setup_py)

    ep_dict = {}
    for node in ast.walk(tree):
        if isinstance(node, ast.keyword) and node.arg == "entry_points":
            if isinstance(node.value, ast.Dict):
                for k_node, v_node in zip(node.value.keys, node.value.values):
                    if isinstance(k_node, ast.Constant) and isinstance(k_node.value, str):
                        group = k_node.value
                        items = []
                        if isinstance(v_node, ast.List):
                            for elt in v_node.elts:
                                if isinstance(elt, ast.Constant) and isinstance(elt.value, str):
                                    items.append(elt.value)
                        elif isinstance(v_node, ast.BinOp) and isinstance(v_node.left, ast.List):
                            for elt in v_node.left.elts:
                                if isinstance(elt, ast.Constant) and isinstance(elt.value, str):
                                    items.append(elt.value)
                        if items:
                            ep_dict[group] = items

    with open(os.path.join(dist_info, "METADATA"), "w", encoding="utf-8") as f:
        f.write("Metadata-Version: 2.1\nName: qubes\nVersion: 4.3.0\n")

    with open(os.path.join(dist_info, "entry_points.txt"), "w", encoding="utf-8") as f:
        for group, items in ep_dict.items():
            f.write(f"[{group}]\n")
            for item in items:
                f.write(f"{item}\n")
            f.write("\n")

    if out_dir not in sys.path:
        sys.path.insert(0, out_dir)
    return dist_info
