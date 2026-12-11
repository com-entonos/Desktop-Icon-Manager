//
//  DockerHelper.swift
//  DIM
//
//  Created by G.J. Parker on 5/17/25.
//  Copyright © 2025 G.J. Parker. All rights reserved.
//


import AppKit
import OSLog

extension Notification.Name {
    static let doRestore = Notification.Name("doRestore")
    static let doMemorize = Notification.Name("doMemorize")
    static let doAdd = Notification.Name("doAdd")
    static let newArrangement = Notification.Name("newArrangement")
}

// What a Dock menu item means. The notification mapping is deliberately NOT the
// intuitive one ("Memorize" -> .doAdd, "Purge" -> .doMemorize): the notification
// names predate the current UI wording. Don't "fix" this without checking the
// observers in ViewController.viewDidLoad.
enum DockAction {
    case restore, memorize, purge
    var notification : Notification.Name {
        switch self {
        case .restore: return .doRestore
        case .memorize: return .doAdd
        case .purge: return .doMemorize
        }
    }
}

enum HelperAction { case quitForNow, stop, start, editActions }

class DockHelper {
    let BundleID = Bundle.main.object(forInfoDictionaryKey: "CFBundleIdentifier") as? String ?? bDIM.bID
    var allArrangements = [String]()
    var nameList : [String]? = nil

    init() {
        NotificationCenter.default.addObserver(forName: .newArrangement, object: nil, queue: .main, using: { notice in  // listen for new arrangment list -> newList
            self.nameList = notice.object as? [String] ?? nil
            //if #available(macOS 11.0, *) { Logger.diag.log("notice recieved: \(notice.name.rawValue, privacy: .public) nameList=\(self.nameList ?? [], privacy: .private(mask: .hash))<") }
        })
    }
   
    func dockMenu() -> NSMenu? {
        allArrangements.removeAll()
        if let a = nameList {
            allArrangements = a
            //if #available(macOS 11.0, *) { Logger.diag.log("  from nameList: \(self.allArrangements.count,privacy: .public) nameList=\(self.allArrangements, privacy: .private(mask: .hash))<>\(self.BundleID, privacy: .public)<>\(Bundle.main.bundleIdentifier!, privacy: .public)<") }
        } else if let a = UserDefaults.standard.array(forKey: "orderedArrangements") as? [String] {
            allArrangements = a
            //if #available(macOS 11.0, *) { Logger.diag.log("  from UserDefaults: \(self.allArrangements.count,privacy: .public) allArrangements=\(self.allArrangements, privacy: .private(mask: .hash))<>\(self.BundleID, privacy: .public)<>\(Bundle.main.bundleIdentifier!, privacy: .public)<") }
        } else if let a = CFPreferencesCopyAppValue("orderedArrangements" as CFString, BundleID as CFString) as? [String] {
            allArrangements = a
            //if #available(macOS 11.0, *) { Logger.diag.log("  from CFPrefs: \(self.allArrangements.count,privacy: .public) allArrangements=\(self.allArrangements, privacy: .private(mask: .hash))<>\(self.BundleID, privacy: .public)<>\(Bundle.main.bundleIdentifier!, privacy: .public)<") }
        } else {
            DIMLog.error("no orderedArrangements in >\(self.BundleID)<>\(Bundle.main.bundleIdentifier!)<")
            //allArrangements = ["must be one"]
            return nil
        }
        
        let menu = NSMenu()
        for index in -1..<(allArrangements.count > 1 ? allArrangements.count : 0) {
            let it = NSMenuItem(title: "Restore\(index < 0 ? "" : (" " + allArrangements[index]))", action: #selector(self.selectDMI(_:)), keyEquivalent: ""); it.target = self; it.tag = index
            it.representedObject = DockAction.restore
            menu.addItem(it)
        }
        menu.addItem(NSMenuItem.separator())
        for index in -1..<(allArrangements.count > 1 ? allArrangements.count : 0) {
            let it = NSMenuItem(title: "Memorize\(index < 0 ? "" : (" " + allArrangements[index]))", action: #selector(self.selectDMI(_:)), keyEquivalent: ""); it.target = self; it.tag = index
            it.representedObject = DockAction.memorize
            let itA = NSMenuItem(title: "Purge\(index < 0 ? "" : (" " + allArrangements[index]))", action: #selector(self.selectDMI(_:)), keyEquivalent: "");itA.target = self; itA.tag = index; itA.isAlternate = true; itA.keyEquivalentModifierMask = .option
            itA.representedObject = DockAction.purge
            menu.addItem(it)
            menu.addItem(itA)
        }
        return menu
    }
    @objc func selectDMI(_ sender: NSMenuItem) {
        guard let action = sender.representedObject as? DockAction else {preconditionFailure("Dock menu item missing DockAction — check dockMenu()")}
        let noticeName = action.notification
        let name = sender.tag < 0 ? "<current>" : allArrangements[sender.tag]
        DIMLog.info("DockHelper.selectDMI sending notice: \(sender.tag) \(noticeName.rawValue) with following name...")
        DIMLog.infoPrivate(" with name=\(name)<")
        NotificationCenter.default.post(name: noticeName, object: sender.tag < 0 ? nil : name)
    }
}
