import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:my_application2/mainlogin.dart';
import 'editblogpage.dart';
import 'profilepage.dart';
import 'package:share_plus/share_plus.dart';
import 'addblogpage.dart';
import 'blogdetailspage.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController searchController =
  TextEditingController();

  String searchText = "";
  Future<void> logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    User? user = FirebaseAuth.instance.currentUser;

    return  Scaffold(
        appBar: AppBar(
          title: const Text("Blog App"),
          actions: [
            IconButton(
              icon: Icon(
                Theme.of(context).brightness == Brightness.dark
                    ? Icons.light_mode
                    : Icons.dark_mode,
              ),
              onPressed: () {
                MyAppLog.of(context).toggleTheme();
              },
            ),

            IconButton(
              onPressed: () => logout(context),
              icon: const Icon(Icons.logout),
            ),

            IconButton(
              icon: const Icon(Icons.person),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                    const ProfilePage(),
                  ),
                );
              },
            ),
          ],
        ),

        floatingActionButton: FloatingActionButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                const AddBlogPage(),
              ),
            );
          },
          child: const Icon(Icons.add),
        ),

        body: Column(
            children: [

              Padding(
                padding: const EdgeInsets.all(10),
                child: TextField(
                  controller: searchController,
                  decoration: InputDecoration(
                    hintText: "Search Blogs...",
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius:
                      BorderRadius.circular(15),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      searchText =
                          value.toLowerCase();
                    });
                  },
                ),
              ),

              Expanded(
                child:StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('blogs')
                      .orderBy('createdAt', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {

                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    if (!snapshot.hasData ||
                        snapshot.data!.docs.isEmpty) {
                      return const Center(
                        child: Text("No Blogs Available"),
                      );
                    }

                    var blogs = snapshot.data!.docs.where((blog) {

                      String title =
                      blog['title']
                          .toString()
                          .toLowerCase();

                      String author =
                      blog['author']
                          .toString()
                          .toLowerCase();

                      return title.contains(searchText) ||
                          author.contains(searchText);

                    }).toList();
                    if (blogs.isEmpty) {
                      return const Center(
                        child: Text(
                          "No matching blogs found",
                        ),
                      );
                    }
                    return ListView.builder(
                        itemCount: blogs.length,
                        itemBuilder: (context, index) {
                          var blog = blogs[index];

                          final List likedBy = blog['likedBy'] ?? [];
                          final bool isLiked = likedBy.contains(user?.uid);

                          return Card(
                            color: Theme.of(context).cardColor,
                            margin: const EdgeInsets.all(10),
                            elevation: 5,

                            child: ListTile(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => BlogDetailsPage(
                                      title: blog['title'],
                                      content: blog['content'],
                                      author: blog['author'],
                                    ),
                                  ),
                                );
                              },

                              leading: user?.uid == blog['uid']
                                  ? IconButton(
                                icon: const Icon(Icons.edit),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => EditBlogPage(
                                        docId: blog.id,
                                        title: blog['title'],
                                        content: blog['content'],
                                      ),
                                    ),
                                  );
                                },
                              )
                                  : null,

                              trailing: user?.uid == blog['uid']
                                  ? IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () async {
                                  bool? confirm = await showDialog(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: const Text("Delete Blog"),
                                      content: const Text(
                                        "Are you sure you want to delete this blog?",
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, false),
                                          child: const Text("No"),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, true),
                                          child: const Text("Yes"),
                                        ),
                                      ],
                                    ),
                                  );

                                  if (confirm == true) {
                                    await FirebaseFirestore.instance
                                        .collection('blogs')
                                        .doc(blog.id)
                                        .delete();
                                  }
                                },
                              )
                                  : null,

                              title: Text(
                                blog['title'],
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),

                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 5),

                                  Text(
                                    blog['content'],
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),

                                  const SizedBox(height: 8),

                                  Text(
                                    "Author: ${blog['author']}",
                                    style: const TextStyle(
                                      color: Colors.grey,
                                    ),
                                  ),

                                  const SizedBox(height: 5),

                                  Row(
                                    children: [
                                      IconButton(
                                        icon: Icon(
                                          isLiked
                                              ? Icons.favorite
                                              : Icons.favorite_border,
                                          color: Colors.red,
                                        ),
                                        onPressed: () async {
                                          if (user == null) return;

                                          if (isLiked) {
                                            await FirebaseFirestore.instance
                                                .collection('blogs')
                                                .doc(blog.id)
                                                .update({
                                              'likedBy':
                                              FieldValue.arrayRemove(
                                                [user.uid],
                                              ),
                                            });
                                          } else {
                                            await FirebaseFirestore.instance
                                                .collection('blogs')
                                                .doc(blog.id)
                                                .update({
                                              'likedBy':
                                              FieldValue.arrayUnion(
                                                [user.uid],
                                              ),
                                            });
                                          }
                                        },
                                      ),

                                      Text(
                                        "${likedBy.length}",
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.share),
                                        onPressed: () async {
                                          await SharePlus.instance.share(
                                            ShareParams(
                                              text: """
📖 ${blog['title']}

${blog['content']}

✍ Author: ${blog['author']}
""",
                                            ),
                                          );
                                        },
                                      ),

                                      if (user?.uid == blog['uid'])
                                        IconButton(
                                          icon: const Icon(Icons.delete),
                                          onPressed: () async {
                                            await FirebaseFirestore.instance
                                                .collection('blogs')
                                                .doc(blog.id)
                                                .delete();
                                          },
                                        ),
                                    ],
                                  ),

                                  if (user != null)
                                    Text(
                                      "Logged in as: ${user.email}",
                                      style: const TextStyle(
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        }
                    );
                  },
                ),

              )
            ]));
  }
}