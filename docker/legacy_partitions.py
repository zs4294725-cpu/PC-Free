#!/usr/bin/env python3
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

UNATTEND_NS = "urn:schemas-microsoft-com:unattend"
WCM_NS = "http://schemas.microsoft.com/WMIConfig/2002/State"
ET.register_namespace("", UNATTEND_NS)
ET.register_namespace("wcm", WCM_NS)


def element(name: str, text: str | None = None) -> ET.Element:
    node = ET.Element(f"{{{UNATTEND_NS}}}{name}")
    if text is not None:
        node.text = text
    return node


def add_create_partition(parent: ET.Element, order: str, *,
                        size: str | None = None, extend: bool = False) -> None:
    action = f"{{{WCM_NS}}}action"
    partition = ET.SubElement(parent, f"{{{UNATTEND_NS}}}CreatePartition", {action: "add"})
    partition.append(element("Order", order))
    partition.append(element("Type", "Primary"))
    if size:
        partition.append(element("Size", size))
    if extend:
        partition.append(element("Extend", "true"))


def add_modify_partition(parent: ET.Element, order: str, partition_id: str, *,
                         active: bool = False, label: str) -> None:
    action = f"{{{WCM_NS}}}action"
    partition = ET.SubElement(parent, f"{{{UNATTEND_NS}}}ModifyPartition", {action: "add"})
    partition.append(element("Order", order))
    partition.append(element("PartitionID", partition_id))
    if active:
        partition.append(element("Active", "true"))
    partition.append(element("Format", "NTFS"))
    partition.append(element("Label", label))
    if partition_id == "2":
        partition.append(element("Letter", "C"))


def main() -> None:
    if len(sys.argv) != 2:
        raise SystemExit("usage: legacy_partitions.py ANSWER_FILE")

    answer_file = Path(sys.argv[1])
    tree = ET.parse(answer_file)
    root = tree.getroot()
    setup = root.find(
        f"./{{{UNATTEND_NS}}}settings[@pass='windowsPE']/"
        f"{{{UNATTEND_NS}}}component[@name='Microsoft-Windows-Setup']"
    )
    disk_configurations = [] if setup is None else setup.findall(f"{{{UNATTEND_NS}}}DiskConfiguration")
    if len(disk_configurations) != 1:
        raise SystemExit("Expected one Windows Setup DiskConfiguration node")

    disks = disk_configurations[0].findall(f"{{{UNATTEND_NS}}}Disk")
    if len(disks) != 1:
        raise SystemExit("Expected one Windows Setup Disk node")

    disk = disks[0]
    original_partitions = []
    for name in ("CreatePartitions", "ModifyPartitions"):
        nodes = disk.findall(f"{{{UNATTEND_NS}}}{name}")
        if len(nodes) != 1:
            raise SystemExit(f"Expected one {name} node")
        original_partitions.append(nodes[0])

    for node in original_partitions:
        disk.remove(node)

    create = element("CreatePartitions")
    add_create_partition(create, "1", size="500")
    add_create_partition(create, "2", extend=True)

    modify = element("ModifyPartitions")
    add_modify_partition(modify, "1", "1", active=True, label="System")
    add_modify_partition(modify, "2", "2", label="Windows")

    insert_at = next(
        (index + 1 for index, child in enumerate(disk)
         if child.tag == f"{{{UNATTEND_NS}}}WillWipeDisk"),
        len(disk),
    )
    disk.insert(insert_at, create)
    disk.insert(insert_at + 1, modify)
    tree.write(answer_file, encoding="UTF-8", xml_declaration=True)


if __name__ == "__main__":
    main()
